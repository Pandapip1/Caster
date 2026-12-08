module line_reverse #(
    parameter BUFDEPTH = 11,
    parameter PIXWIDTH = 32
) (
    input wire clk,
    input wire rst,
    input wire [BUFDEPTH-1:0] width,
    input wire [PIXWIDTH-1:0] pix_in,
    input wire pix_in_en,
    input wire pix_out_ready,
    output wire [PIXWIDTH-1:0] pix_out,
    output reg pix_out_valid
);
    localparam MAXWIDTH = 1 << BUFDEPTH;
    reg wr_buffer;
    wire rd_buffer = !wr_buffer;
    reg buf0_valid;
    reg buf1_valid;
    wire rd_buffer_valid = (rd_buffer) ? buf1_valid : buf0_valid;

    reg [PIXWIDTH-1:0] buf0 [0:MAXWIDTH-1];
    reg [PIXWIDTH-1:0] buf1 [0:MAXWIDTH-1];
    reg [BUFDEPTH-1:0] rdptr;
    reg [BUFDEPTH-1:0] wrptr;
    
    wire [BUFDEPTH-1:0] rdptr_next = rdptr - 'd1;
    wire [BUFDEPTH-1:0] wrptr_next = wrptr + 'd1;
    // pix_out holds the word at rdptr_next; once taken, load the one below
    wire pix_out_take = pix_out_valid && pix_out_ready;
    wire [BUFDEPTH-1:0] rdaddr = pix_out_take ? (rdptr_next - 'd1) : rdptr_next;
    wire [PIXWIDTH-1:0] pix_in_r;
    generate // Should have been a for loop
        if (PIXWIDTH == 16) begin
            assign pix_in_r = {pix_in[7:0], pix_in[15:8]};
        end else if (PIXWIDTH == 32) begin
            assign pix_in_r = {pix_in[7:0], pix_in[15:8], pix_in[23:16], pix_in[31:24]};
        end
    endgenerate

    // One registered read port per buffer, mux after the registers, so
    // that both buffers map to block RAM
    reg [PIXWIDTH-1:0] buf0_q;
    reg [PIXWIDTH-1:0] buf1_q;
    reg buf_q_sel;
    assign pix_out = buf_q_sel ? buf1_q : buf0_q;

    always @(posedge clk) begin
        if (pix_in_en && !wr_buffer)
            buf0[wrptr] <= pix_in_r;
        if (rd_buffer_valid)
            buf0_q <= buf0[rdaddr];
    end

    always @(posedge clk) begin
        if (pix_in_en && wr_buffer)
            buf1[wrptr] <= pix_in_r;
        if (rd_buffer_valid)
            buf1_q <= buf1[rdaddr];
    end

    always @(posedge clk) begin
        // WR
        if (pix_in_en) begin
            wrptr <= wrptr_next;
            if (wrptr_next == width) begin
                wrptr <= 'd0;
                if (wr_buffer) begin
                    buf1_valid <= 'd1;
                end
                else begin
                    buf0_valid <= 'd1;
                end
                wr_buffer <= ~wr_buffer;
            end
        end
        
        // RD
        if (rd_buffer_valid) begin
            pix_out_valid <= 1'b1;
            buf_q_sel <= rd_buffer;
            if (pix_out_take) begin
                rdptr <= rdptr_next;
                if (rdptr_next == 'd0) begin
                    rdptr <= width;
                    pix_out_valid <= 1'b0;
                    if (rd_buffer) begin
                        buf1_valid <= 'd0;
                    end
                    else begin
                        buf0_valid <= 'd0;
                    end
                end
            end
        end
        else begin
            pix_out_valid <= 1'b0;
        end

        if (rst) begin
            rdptr <= width;
            wrptr <= 'd0;
            wr_buffer <= 1'b0;
            buf0_valid <= 1'b0;
            buf1_valid <= 1'b0;
            pix_out_valid <= 1'b0;
        end
    end

endmodule
