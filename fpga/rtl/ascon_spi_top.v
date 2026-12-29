`timescale 1ns / 1ps

module ascon_spi_top #(
    parameter MAX_DATA_BYTES = 256
)(
    input wire sys_clk,
    input wire reset,

    input wire sclk,
    input wire cs_n,
    input wire mosi,
    output wire miso,

    input wire [7:0] tx_data,

    output wire [127:0] ciphertext_block,
    output wire ciphertext_valid,
    output wire [4:0] ciphertext_length,

    output wire [127:0] tag,

    output wire busy,
    output wire done,
    output wire packet_error,

    output wire fifo_full,
    output wire overflow
);

    wire [7:0] fifo_rd_data;
    wire fifo_empty;
    wire fifo_rd_en;

    spi_fifo_bridge spi_bridge (
        .reset(reset),
        .sclk(sclk),
        .cs_n(cs_n),
        .mosi(mosi),
        .miso(miso),

        .tx_data(tx_data),

        .sys_clk(sys_clk),
        .fifo_rd_en(fifo_rd_en),
        .fifo_rd_data(fifo_rd_data),
        .fifo_empty(fifo_empty),
        .fifo_full(fifo_full),
        .overflow(overflow)
    );

    ascon_packet_engine #(
        .MAX_DATA_BYTES(MAX_DATA_BYTES)
    ) packet_engine (
        .clk(sys_clk),
        .reset(reset),

        .fifo_empty(fifo_empty),
        .fifo_data(fifo_rd_data),
        .fifo_rd_en(fifo_rd_en),

        .ciphertext_block(ciphertext_block),
        .ciphertext_valid(ciphertext_valid),
        .ciphertext_length(ciphertext_length),

        .tag(tag),

        .busy(busy),
        .done(done),
        .packet_error(packet_error)
    );

endmodule
