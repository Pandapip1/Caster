`timescale 1ns / 1ps
`default_nettype none

// vin_dpi as vin.v instantiates it: an 18-bit DPI pixel bus
module vin_dpi_ports_tb;

    reg clk_reset = 1'b0;
    reg dpi_pclk = 1'b0;
    always #15 clk_reset = ~clk_reset;
    always #5 dpi_pclk = ~dpi_pclk;

    reg rst;
    reg [17:0] dpi_pixel;
    wire [35:0] v_pixel;
    wire v_valid;

    vin_dpi uut (
        .rst(rst),
        .clk_reset(clk_reset),
        .dpi_vsync(1'b0),
        .dpi_hsync(1'b0),
        .dpi_pclk(dpi_pclk),
        .dpi_de(1'b1),
        .dpi_pixel(dpi_pixel),
        .v_vsync(),
        .v_hsync(),
        .v_pclk(),
        .v_de(),
        .v_pixel(v_pixel),
        .v_halfpclk(),
        .v_valid(v_valid)
    );

    task fail;
        input [511:0] message;
        begin
            $display("FAIL: %0s at time %0t", message, $time);
            $fatal(1);
        end
    endtask

    initial begin
        rst = 1'b1;
        dpi_pixel = 18'h2a5c3;
        #100;
        rst = 1'b0;
        wait (v_valid);
        #200;
        if (v_pixel !== {2{18'h2a5c3}})
            fail("v_pixel is not two copies of the DPI pixel");
        $display("vin_dpi_ports_tb completed at time %0t", $time);
        $finish;
    end

endmodule

// Behavioural stand-ins for the Spartan-6 clock primitives
module IBUFG (input wire I, output wire O);
    assign O = I;
endmodule

module BUFG (input wire I, output wire O);
    assign O = I;
endmodule

module DCM_SP #(
    parameter real CLKDV_DIVIDE = 2.0,
    parameter integer CLKFX_DIVIDE = 1,
    parameter integer CLKFX_MULTIPLY = 4,
    parameter CLKIN_DIVIDE_BY_2 = "FALSE",
    parameter real CLKIN_PERIOD = 10.0,
    parameter CLKOUT_PHASE_SHIFT = "NONE",
    parameter CLK_FEEDBACK = "1X",
    parameter DESKEW_ADJUST = "SYSTEM_SYNCHRONOUS",
    parameter integer PHASE_SHIFT = 0,
    parameter STARTUP_WAIT = "FALSE"
) (
    input wire CLKIN, input wire CLKFB, input wire RST, input wire PSCLK, input wire PSEN, input wire PSINCDEC, input wire DSSEN,
    output wire CLK0, output wire CLK90, output wire CLK180, output wire CLK270, output wire CLK2X, output wire CLK2X180,
    output reg CLKFX = 1'b0, output wire CLKFX180, output reg CLKDV = 1'b0, output wire PSDONE, output reg LOCKED = 1'b0,
    output wire [7:0] STATUS
);
    assign CLK0 = CLKIN;
    assign {CLK90, CLK180, CLK270, CLK2X, CLK2X180, PSDONE} = 6'd0;
    assign CLKFX180 = ~CLKFX;
    assign STATUS = 8'd0;
    reg [3:0] count = 4'd0;
    always @(posedge CLKIN) begin
        CLKDV <= ~CLKDV;
        if (!CLKDV)
            CLKFX <= ~CLKFX;
        if (RST) begin
            count <= 4'd0;
            LOCKED <= 1'b0;
        end
        else if (count != 4'd15)
            count <= count + 4'd1;
        else
            LOCKED <= 1'b1;
    end
endmodule

`default_nettype wire
