`timescale 1ns / 1ps
`default_nettype none

// Behavioural models of the Spartan-6 primitives and IP that vin.v uses,
// for vin_cdc_tb. Clocks have zero insertion delay; LOCKED and the FPD-Link
// valid flag rise a free-running time after reset, with no relation to any
// clock edge, as the DCM and PLL data sheets specify.

module IBUFG (
    input  wire I,
    output wire O
);
    assign O = I;
endmodule

module BUFG (
    input  wire I,
    output wire O
);
    assign O = I;
endmodule

module BUFGMUX (
    input  wire I0,
    input  wire I1,
    input  wire S,
    output wire O
);
    assign O = S ? I1 : I0;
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
    input  wire       CLKIN,
    input  wire       CLKFB,
    input  wire       RST,
    input  wire       PSCLK,
    input  wire       PSEN,
    input  wire       PSINCDEC,
    input  wire       DSSEN,
    output wire       CLK0,
    output wire       CLK90,
    output wire       CLK180,
    output wire       CLK270,
    output wire       CLK2X,
    output wire       CLK2X180,
    output reg        CLKFX,
    output wire       CLKFX180,
    output reg        CLKDV,
    output wire       PSDONE,
    output reg        LOCKED,
    output wire [7:0] STATUS
);
    // CLKDV = CLKIN / 2 and CLKFX = CLKIN / 4, the settings vin_dpi uses.
    real lock_time = 1000.0;
    reg running = 1'b0;

    initial begin
        CLKDV = 1'b0;
        CLKFX = 1'b0;
        LOCKED = 1'b0;
    end

    assign CLK0 = running & CLKIN;
    assign CLK90 = 1'b0;
    assign CLK180 = 1'b0;
    assign CLK270 = 1'b0;
    assign CLK2X = 1'b0;
    assign CLK2X180 = 1'b0;
    assign CLKFX180 = ~CLKFX;
    assign PSDONE = 1'b0;
    assign STATUS = 8'd0;

    always @(posedge CLKIN) begin
        if (running) begin
            CLKDV <= ~CLKDV;
            if (!CLKDV)
                CLKFX <= ~CLKFX;
        end
    end

    always @(RST) begin
        if (RST) begin
            running = 1'b0;
            LOCKED = 1'b0;
            CLKDV = 1'b0;
            CLKFX = 1'b0;
        end
    end

    always @(negedge RST) begin
        fork
            @(negedge CLKIN) running = 1'b1;
            #(lock_time) LOCKED = !RST;
        join
        lock_time = lock_time + 0.7;
    end
endmodule

module vin_fpdlink #(
    parameter integer LANES = 6,
    parameter CLK_INVERT = 1'b0,
    parameter CH_INVERT = 6'b000000
) (
    input  wire         rst,
    input  wire         fpdlink_cp,
    input  wire         fpdlink_cn,
    input  wire [2:0]   fpdlink_odd_p,
    input  wire [2:0]   fpdlink_odd_n,
    input  wire [2:0]   fpdlink_even_p,
    input  wire [2:0]   fpdlink_even_n,
    output wire         v_vsync,
    output wire         v_hsync,
    output wire         v_pclk,
    output wire         v_de,
    output wire [47:0]  v_pixel,
    output reg          v_halfpclk,
    output reg          v_valid
);
    // Pixel clock recovered from fpdlink_cp; valid after the receiver's
    // PLL locks.
    real lock_time = 300.0;

    initial begin
        v_halfpclk = 1'b0;
        v_valid = 1'b0;
    end

    assign v_pclk = fpdlink_cp;
    assign v_vsync = 1'b0;
    assign v_hsync = 1'b0;
    assign v_de = 1'b1;
    assign v_pixel = 48'd0;

    always @(posedge fpdlink_cp)
        v_halfpclk <= ~v_halfpclk;

    always @(posedge rst)
        v_valid = 1'b0;

    always @(negedge rst) begin
        #(lock_time) v_valid = !rst;
        lock_time = lock_time + 0.7;
    end
endmodule

module vi_fifo (
    input  wire        rst,
    input  wire        wr_clk,
    input  wire [15:0] din,
    input  wire        wr_en,
    output wire        full,
    input  wire        rd_clk,
    input  wire        rd_en,
    output wire [31:0] dout,
    output wire        empty
);
    assign full = 1'b0;
    assign dout = 32'd0;
    assign empty = 1'b1;
endmodule

`default_nettype wire
