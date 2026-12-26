`timescale 1ns / 1ps

module ascon_packet_engine #(
    parameter MAX_DATA_BYTES = 256
)(
    input wire clk,
    input wire reset,

    input wire fifo_empty,
    input wire [7:0] fifo_data,
    output wire fifo_rd_en,

    output wire [127:0] ciphertext_block,
    output wire ciphertext_valid,
    output wire [4:0] ciphertext_length,

    output wire [127:0] tag,

    output wire busy,
    output wire done,
    output wire packet_error
);

    wire [7:0] command;
    wire [15:0] ad_length;
    wire [15:0] plaintext_length;

    wire [127:0] key;
    wire [127:0] nonce;

    wire [MAX_DATA_BYTES*8-1:0] ad_buffer;
    wire [MAX_DATA_BYTES*8-1:0] plaintext_buffer;

    wire packet_valid;

    wire engine_start;
    wire [127:0] engine_key;
    wire [127:0] engine_nonce;

    wire [127:0] engine_ad_block;
    wire engine_ad_valid;
    wire engine_ad_last;
    wire engine_ad_empty;
    wire engine_ad_ready;

    wire [127:0] engine_plaintext_block;
    wire engine_plaintext_valid;
    wire engine_plaintext_last;
    wire [4:0] engine_plaintext_length;
    wire engine_plaintext_ready;

    wire engine_busy;
    wire engine_done;

    wire sequencer_busy;
    wire sequencer_done;

    ascon_command_parser #(
        .MAX_DATA_BYTES(MAX_DATA_BYTES)
    ) parser (
        .clk(clk),
        .reset(reset),

        .fifo_empty(fifo_empty),
        .fifo_data(fifo_data),
        .fifo_rd_en(fifo_rd_en),

        .command(command),
        .ad_length(ad_length),
        .plaintext_length(plaintext_length),

        .key(key),
        .nonce(nonce),

        .ad_buffer(ad_buffer),
        .plaintext_buffer(plaintext_buffer),

        .packet_valid(packet_valid),
        .packet_error(packet_error)
    );

    ascon_block_sequencer #(
        .MAX_DATA_BYTES(MAX_DATA_BYTES)
    ) sequencer (
        .clk(clk),
        .reset(reset),

        .packet_valid(packet_valid),
        .packet_ad_length(ad_length),
        .packet_plaintext_length(plaintext_length),
        .packet_key(key),
        .packet_nonce(nonce),
        .packet_ad_buffer(ad_buffer),
        .packet_plaintext_buffer(plaintext_buffer),

        .engine_start(engine_start),
        .engine_key(engine_key),
        .engine_nonce(engine_nonce),

        .engine_ad_block(engine_ad_block),
        .engine_ad_valid(engine_ad_valid),
        .engine_ad_last(engine_ad_last),
        .engine_ad_empty(engine_ad_empty),
        .engine_ad_ready(engine_ad_ready),

        .engine_plaintext_block(engine_plaintext_block),
        .engine_plaintext_valid(engine_plaintext_valid),
        .engine_plaintext_last(engine_plaintext_last),
        .engine_plaintext_length(engine_plaintext_length),
        .engine_plaintext_ready(engine_plaintext_ready),

        .ciphertext_block(ciphertext_block),
        .ciphertext_valid(ciphertext_valid),
        .ciphertext_length(ciphertext_length),

        .engine_busy(engine_busy),
        .engine_done(engine_done),

        .busy(sequencer_busy),
        .done(sequencer_done)
    );

    ascon_aead128 aead (
        .clk(clk),
        .reset(reset),
        .start(engine_start),

        .key(engine_key),
        .nonce(engine_nonce),

        .ad_block(engine_ad_block),
        .ad_valid(engine_ad_valid),
        .ad_last(engine_ad_last),
        .ad_empty(engine_ad_empty),
        .ad_ready(engine_ad_ready),

        .plaintext_block(engine_plaintext_block),
        .plaintext_valid(engine_plaintext_valid),
        .plaintext_last(engine_plaintext_last),
        .plaintext_length(engine_plaintext_length),
        .plaintext_ready(engine_plaintext_ready),

        .ciphertext_block(ciphertext_block),
        .ciphertext_valid(ciphertext_valid),
        .ciphertext_length(ciphertext_length),

        .tag(tag),
        .busy(engine_busy),
        .done(engine_done)
    );

    assign busy = sequencer_busy;
    assign done = sequencer_done;

endmodule
