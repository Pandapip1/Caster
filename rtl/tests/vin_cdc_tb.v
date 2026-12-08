`timescale 1ns / 1ps
`default_nettype none

// Setup / hold check on a signal at the flip-flops of one clock domain.
// A change at the same time as a clock edge is launched by that edge.
// RELEASE_ONLY checks only the falling edge of an active-high reset.
module vin_cdc_check #(
    parameter W = 1,
    parameter RELEASE_ONLY = 0,
    parameter NAME = "signal"
) (
    input  wire         clk,
    input  wire [W-1:0] d
);
    localparam real T_SETUP = 1.0;
    localparam real T_HOLD = 0.5;

    realtime last_edge = -1.0e9;
    realtime last_change = -1.0e9;
    integer violations = 0;
    reg [W-1:0] last_d;

    task violation;
        input [8*16-1:0] kind;
        begin
            if (violations < 4)
                $display("%0s %0s violation at time %0t", NAME, kind, $realtime);
            violations = violations + 1;
        end
    endtask

    always @(posedge clk) begin
        if (($realtime > last_change) && ($realtime - last_change < T_SETUP))
            violation("setup");
        last_edge = $realtime;
    end

    always @(d) begin
        if ((^d !== 1'bx) && (^last_d !== 1'bx) &&
                (!RELEASE_ONLY || (d == {W{1'b0}}))) begin
            if (($realtime > last_edge) && ($realtime - last_edge < T_HOLD))
                violation("hold");
            last_change = $realtime;
        end
        last_d = d;
    end
endmodule

module vin_cdc_tb;

    // CLK_IN, DPI pixel clock and FPD-Link pixel clock: unrelated
    reg clk_internal = 1'b0;
    reg dpi_pclk = 1'b0;
    reg fpdlink_cp = 1'b0;
    always #15.0 clk_internal = ~clk_internal;
    always #4.7 dpi_pclk = ~dpi_pclk;
    always #6.15 fpdlink_cp = ~fpdlink_cp;

    reg rst;
    reg [2:0] source_select;
    reg [11:0] exp_hact;
    reg [11:0] exp_vact;
    reg [11:0] exp_htotal;
    reg [11:0] exp_min_vtotal;
    wire v_pclk;

    localparam SRC_INTERNAL = 3'd0;
    localparam SRC_DPI = 3'd1;
    localparam SRC_FPDLINK = 3'd2;

    vin uut (
        .rst(rst),
        .clk_internal(clk_internal),
        .rst_internal(rst),
        .source_select(source_select),
        .source_reset(1'b0),
        .exp_hact(exp_hact),
        .exp_vact(exp_vact),
        .exp_htotal(exp_htotal),
        .exp_min_vtotal(exp_min_vtotal),
        .dpi_vsync(1'b0),
        .dpi_hsync(1'b0),
        .dpi_pclk(dpi_pclk),
        .dpi_de(1'b0),
        .dpi_pixel(18'd0),
        .fpdlink_cp(fpdlink_cp),
        .fpdlink_cn(~fpdlink_cp),
        .fpdlink_odd_p(3'd0),
        .fpdlink_odd_n(3'd7),
        .fpdlink_even_p(3'd0),
        .fpdlink_even_n(3'd7),
        .v_vsync(),
        .v_pclk(v_pclk),
        .v_pixel(),
        .v_valid(),
        .v_ready(1'b1),
        .dpi_stable(),
        .dpi_supported(),
        .dpi_meas_hact(),
        .dpi_meas_vact(),
        .dpi_meas_htotal(),
        .dpi_meas_vtotal(),
        .fpdlink_stable(),
        .fpdlink_supported(),
        .fpdlink_meas_hact(),
        .fpdlink_meas_vact(),
        .fpdlink_meas_htotal(),
        .fpdlink_meas_vtotal(),
        .dpi_present(),
        .fpdlink_present(),
        .dpi_vsync_raw(),
        .fpdlink_vsync_raw(),
        .vi_fifo_full(),
        .vi_fifo_empty(),
        .debug()
    );

    integer i;
    reg failed = 0;

    // Expected timing at each timing monitor
    vin_cdc_check #(.W(48), .NAME("dpi_monitor exp_*")) chk_dpi_exp (
        .clk(uut.dpi_monitor.clk),
        .d({uut.dpi_monitor.exp_hact, uut.dpi_monitor.exp_vact,
            uut.dpi_monitor.exp_htotal, uut.dpi_monitor.exp_min_vtotal})
    );
    vin_cdc_check #(.W(48), .NAME("fpdlink_monitor exp_*")) chk_fpdlink_exp (
        .clk(uut.fpdlink_monitor.clk),
        .d({uut.fpdlink_monitor.exp_hact, uut.fpdlink_monitor.exp_vact,
            uut.fpdlink_monitor.exp_htotal, uut.fpdlink_monitor.exp_min_vtotal})
    );

    // Reset of each timing monitor (rst || !lock), release only
    vin_cdc_check #(.RELEASE_ONLY(1), .NAME("dpi_monitor reset")) chk_dpi_rst (
        .clk(uut.dpi_monitor.clk),
        .d(uut.dpi_monitor.rst || !uut.dpi_monitor.lock)
    );
    vin_cdc_check #(.RELEASE_ONLY(1), .NAME("fpdlink_monitor reset")) chk_fpdlink_rst (
        .clk(uut.fpdlink_monitor.clk),
        .d(uut.fpdlink_monitor.rst || !uut.fpdlink_monitor.lock)
    );

    // Source select in the input pixel clock domain
    vin_cdc_check #(.NAME("vi_select")) chk_vi_select (
        .clk(uut.vi_pclk),
        .d(uut.vi_select)
    );
    vin_cdc_check #(.NAME("vi_fifo wr_en")) chk_vi_wr_en (
        .clk(uut.vi_fifo.wr_clk),
        .d(uut.vi_fifo.wr_en)
    );

    // The caster CSRs are written in the EPDC clock domain (v_pclk)
    task csr_write_exp;
        input [11:0] value;
        begin
            @(posedge v_pclk);
            exp_hact <= value;
            exp_vact <= ~value;
            exp_htotal <= value + 12'd1;
            exp_min_vtotal <= value ^ 12'h5a5;
        end
    endtask

    task csr_write_source;
        input [2:0] value;
        begin
            @(posedge v_pclk);
            source_select <= value;
        end
    endtask

    task wait_locked;
        begin
            wait (uut.v_dpi_valid && uut.v_fpdlink_valid);
            #100;
        end
    endtask

    task check;
        input integer violations;
        input [8*32-1:0] name;
        begin
            if (violations != 0) begin
                $display("FAIL: %0d setup / hold violations on %0s", violations, name);
                failed = 1;
            end
        end
    endtask

    initial begin
        rst = 1'b1;
        source_select = SRC_INTERNAL;
        exp_hact = 12'd0;
        exp_vact = 12'd0;
        exp_htotal = 12'd0;
        exp_min_vtotal = 12'd0;
        #200;
        rst = 1'b0;
        wait_locked();

        // CSR writes while the internal source is selected
        for (i = 0; i < 200; i = i + 1)
            csr_write_exp(i * 12'd37);

        // Source changes
        for (i = 0; i < 60; i = i + 1) begin
            csr_write_source(SRC_FPDLINK);
            repeat (5) @(posedge v_pclk);
            csr_write_source(SRC_INTERNAL);
            repeat (3) @(posedge v_pclk);
            csr_write_source(SRC_DPI);
            repeat (4) @(posedge v_pclk);
            csr_write_source(SRC_INTERNAL);
            repeat (3) @(posedge v_pclk);
        end

        // Resets, each followed by the inputs locking again
        for (i = 0; i < 24; i = i + 1) begin
            #(97.3 + i * 13.1);
            rst = 1'b1;
            #150;
            rst = 1'b0;
            wait_locked();
        end

        check(chk_dpi_exp.violations, "dpi_monitor exp_*");
        check(chk_fpdlink_exp.violations, "fpdlink_monitor exp_*");
        check(chk_dpi_rst.violations, "dpi_monitor reset");
        check(chk_fpdlink_rst.violations, "fpdlink_monitor reset");
        check(chk_vi_select.violations, "vi_select");
        check(chk_vi_wr_en.violations, "vi_fifo wr_en");
        if (failed)
            $fatal(1);

        $display("vin_cdc_tb completed at time %0t", $time);
        $finish;
    end

endmodule

`default_nettype wire
