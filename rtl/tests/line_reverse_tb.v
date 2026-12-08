`timescale 1ns / 1ps
`default_nettype none

module line_reverse_tb;

    parameter CLK_PERIOD = 10;
    parameter WIDTH = 5;

    reg clk;
    initial begin
        clk = 1'b0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    reg rst;
    reg [31:0] pix_in;
    reg pix_in_en;
    wire [31:0] pix_out;
    wire pix_out_valid;

    line_reverse #(
        .BUFDEPTH(4),
        .PIXWIDTH(32)
    ) uut (
        .clk(clk),
        .rst(rst),
        .width(WIDTH[3:0]),
        .pix_in(pix_in),
        .pix_in_en(pix_in_en),
        .pix_out_ready(pix_in_en),
        .pix_out(pix_out),
        .pix_out_valid(pix_out_valid)
    );

    task fail;
        input [511:0] message;
        begin
            $display("FAIL: %0s at time %0t", message, $time);
            $fatal(1);
        end
    endtask

    function [31:0] pixel;
        input integer line;
        input integer index;
        begin
            pixel = {line[7:0], index[7:0], 8'h5a, 8'hc3};
        end
    endfunction

    function [31:0] reversed;
        input [31:0] word;
        begin
            reversed = {word[7:0], word[15:8], word[23:16], word[31:24]};
        end
    endfunction

    integer line;
    integer i;
    integer src;

    initial begin
        rst = 1'b1;
        pix_in = 32'd0;
        pix_in_en = 1'b0;
        @(posedge clk);
        #1;
        rst = 1'b0;

        for (line = 0; line < 6; line = line + 1) begin
            for (i = 0; i < WIDTH; i = i + 1) begin
                pix_in = pixel(line, i);
                pix_in_en = 1'b1;
                @(posedge clk);
                if (line > 0) begin
                    if (!pix_out_valid)
                        fail("pix_out_valid low during the next line");
                    // Previous line from its end: the last word twice, the
                    // first word not at all
                    src = (i == 0) ? (WIDTH - 1) : (WIDTH - i);
                    if (pix_out !== reversed(pixel(line - 1, src)))
                        fail("pix_out is not the previous line reversed");
                end
                #1;
            end
            pix_in_en = 1'b0;
            repeat (3) @(posedge clk);
            #1;
        end

        $display("line_reverse_tb completed at time %0t", $time);
        $finish;
    end

endmodule

`default_nettype wire
