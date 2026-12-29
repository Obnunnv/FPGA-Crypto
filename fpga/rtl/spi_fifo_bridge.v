
`timescale 1ns / 1ps

module spi_fifo_bridge(
    input wire reset,
    input wire sclk,
    input wire cs_n,
    input wire mosi,
    output wire miso,
    input wire [7:0] tx_data,
    input wire capture_enable,
    output wire [15:0] tx_byte_index,
    input wire sys_clk,
    input wire fifo_rd_en,
    output wire [7:0] fifo_rd_data,
    output wire fifo_empty,
    output wire fifo_full,
    output reg overflow
);

    wire [7:0] spi_rx_data;
    wire spi_rx_valid;
    wire fifo_wr_full;
    wire fifo_wr_clk;

    assign fifo_full = fifo_wr_full;
    assign fifo_wr_clk = ~sclk;

    spi_slave spi (
        .sclk(sclk),
        .cs_n(cs_n),
        .mosi(mosi),
        .miso(miso),
        .tx_data(tx_data),
        .rx_data(spi_rx_data),
        .rx_valid(spi_rx_valid),
        .tx_byte_index(tx_byte_index)
    );

    async_fifo #(
        .DATA_WIDTH(8),
        .ADDR_WIDTH(4)
    ) fifo (
        .reset(reset),
        .wr_clk(fifo_wr_clk),
        .wr_en(spi_rx_valid && capture_enable && !fifo_wr_full),
        .wr_data(spi_rx_data),
        .full(fifo_wr_full),
        .rd_clk(sys_clk),
        .rd_en(fifo_rd_en),
        .rd_data(fifo_rd_data),
        .empty(fifo_empty)
    );

    always @(negedge sclk or posedge reset) begin
        if (reset)
            overflow <= 0;
        else if (spi_rx_valid && capture_enable && fifo_wr_full)
            overflow <= 1;
    end

endmodule
