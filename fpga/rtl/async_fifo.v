`timescale 1ns / 1ps

module async_fifo #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 4
)(
    input wire reset,

    input wire wr_clk,
    input wire wr_en,
    input wire [DATA_WIDTH-1:0] wr_data,
    output reg full,

    input wire rd_clk,
    input wire rd_en,
    output wire [DATA_WIDTH-1:0] rd_data,
    output reg empty
);

    localparam DEPTH = 1 << ADDR_WIDTH;

    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    reg [ADDR_WIDTH:0] wr_bin;
    reg [ADDR_WIDTH:0] wr_gray;
    reg [ADDR_WIDTH:0] rd_bin;
    reg [ADDR_WIDTH:0] rd_gray;

    (* ASYNC_REG = "TRUE" *) reg [ADDR_WIDTH:0] rd_gray_sync1;
    (* ASYNC_REG = "TRUE" *) reg [ADDR_WIDTH:0] rd_gray_sync2;
    (* ASYNC_REG = "TRUE" *) reg [ADDR_WIDTH:0] wr_gray_sync1;
    (* ASYNC_REG = "TRUE" *) reg [ADDR_WIDTH:0] wr_gray_sync2;

    wire [ADDR_WIDTH:0] wr_bin_next;
    wire [ADDR_WIDTH:0] wr_gray_next;
    wire [ADDR_WIDTH:0] rd_bin_next;
    wire [ADDR_WIDTH:0] rd_gray_next;

    wire wfull_val;
    wire rempty_val;

    assign wr_bin_next = wr_bin + (wr_en && !full);
    assign wr_gray_next = (wr_bin_next >> 1) ^ wr_bin_next;

    assign rd_bin_next = rd_bin + (rd_en && !empty);
    assign rd_gray_next = (rd_bin_next >> 1) ^ rd_bin_next;

    assign wfull_val =
        wr_gray_next ==
        {~rd_gray_sync2[ADDR_WIDTH:ADDR_WIDTH-1],
          rd_gray_sync2[ADDR_WIDTH-2:0]};

    assign rempty_val = rd_gray_next == wr_gray_sync2;

    assign rd_data = mem[rd_bin[ADDR_WIDTH-1:0]];

    always @(posedge wr_clk or posedge reset) begin
        if (reset) begin
            wr_bin <= 0;
            wr_gray <= 0;
            full <= 0;
        end else begin
            wr_bin <= wr_bin_next;
            wr_gray <= wr_gray_next;
            full <= wfull_val;

            if (wr_en && !full)
                mem[wr_bin[ADDR_WIDTH-1:0]] <= wr_data;
        end
    end

    always @(posedge rd_clk or posedge reset) begin
        if (reset) begin
            rd_bin <= 0;
            rd_gray <= 0;
            empty <= 1;
        end else begin
            rd_bin <= rd_bin_next;
            rd_gray <= rd_gray_next;
            empty <= rempty_val;
        end
    end

    always @(posedge wr_clk or posedge reset) begin
        if (reset) begin
            rd_gray_sync1 <= 0;
            rd_gray_sync2 <= 0;
        end else begin
            rd_gray_sync1 <= rd_gray;
            rd_gray_sync2 <= rd_gray_sync1;
        end
    end

    always @(posedge rd_clk or posedge reset) begin
        if (reset) begin
            wr_gray_sync1 <= 0;
            wr_gray_sync2 <= 0;
        end else begin
            wr_gray_sync1 <= wr_gray;
            wr_gray_sync2 <= wr_gray_sync1;
        end
    end

endmodule
