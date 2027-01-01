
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
    (* ASYNC_REG = "TRUE" *) reg capture_sync1;
    (* ASYNC_REG = "TRUE" *) reg capture_sync2;

    assign fifo_full = fifo_wr_full;
    assign fifo_wr_clk = ~sclk;

    // capture_enable is generated in sys_clk and consumed in the SPI domain.
    // Two SCLK stages keep the control stable before a complete received byte
    // is committed on the following falling edge.
    always @(posedge sclk or posedge reset) begin
        if (reset) begin
            capture_sync1 <= 1'b0;
            capture_sync2 <= 1'b0;
        end else begin
            capture_sync1 <= capture_enable;
            capture_sync2 <= capture_sync1;
        end
    end

    spi_slave spi (
        .reset(reset),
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
        .wr_en(spi_rx_valid && capture_sync2 && !fifo_wr_full),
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
        else if (spi_rx_valid && capture_sync2 && fifo_wr_full)
            overflow <= 1;
    end

endmodule
