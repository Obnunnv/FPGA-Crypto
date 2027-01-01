
module ascon_fpga_top(
    input wire sys_clk,
    input wire reset,
    input wire sclk,
    input wire cs_n,
    input wire mosi,
    output wire miso,
    output wire response_available
);

    wire [127:0] ciphertext_block;
    wire ciphertext_valid;
    wire [4:0] ciphertext_length;
    wire [127:0] tag;

    wire busy;
    wire done;
    wire packet_error;
    wire fifo_full;
    wire overflow;

    ascon_spi_top #(
        .MAX_DATA_BYTES(256)
    ) crypto (
        .sys_clk(sys_clk),
        .reset(reset),
        .sclk(sclk),
        .cs_n(cs_n),
        .mosi(mosi),
        .miso(miso),
        .ciphertext_block(ciphertext_block),
        .ciphertext_valid(ciphertext_valid),
        .ciphertext_length(ciphertext_length),
        .tag(tag),
        .busy(busy),
        .done(done),
        .packet_error(packet_error),
        .response_available(response_available),
        .fifo_full(fifo_full),
        .overflow(overflow)
    );

endmodule
