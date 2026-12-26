`timescale 1ns / 1ps

module ascon_aead128(
    input wire clk,
    input wire reset,
    input wire start,

    input wire [127:0] key,
    input wire [127:0] nonce,

    input wire [127:0] ad_block,
    input wire ad_valid,
    input wire ad_last,
    input wire ad_empty,
    output wire ad_ready,

    input wire [127:0] plaintext_block,
    input wire plaintext_valid,
    input wire plaintext_last,
    input wire [4:0] plaintext_length,
    output wire plaintext_ready,

    output wire [127:0] ciphertext_block,
    output wire ciphertext_valid,
    output wire [4:0] ciphertext_length,

    output wire [127:0] tag,
    output reg busy,
    output reg done
);

    localparam IDLE = 4'd0;
    localparam INIT_START = 4'd1;
    localparam INIT_WAIT_BUSY = 4'd2;
    localparam INIT_WAIT_DONE = 4'd3;
    localparam AD_START = 4'd4;
    localparam AD_WAIT_BUSY = 4'd5;
    localparam AD_WAIT_DONE = 4'd6;
    localparam ENC_START = 4'd7;
    localparam ENC_WAIT_BUSY = 4'd8;
    localparam ENC_WAIT_DONE = 4'd9;
    localparam FINAL_START = 4'd10;
    localparam FINAL_WAIT_BUSY = 4'd11;
    localparam FINAL_WAIT_DONE = 4'd12;

    reg [3:0] state;

    reg init_start;
    reg ad_start;
    reg encrypt_start;
    reg finalize_start;

    wire [319:0] init_state;
    wire [319:0] ad_state;
    wire [319:0] encrypt_state;
    wire [319:0] final_state;

    wire init_busy;
    wire init_done;

    wire ad_busy;
    wire ad_done;

    wire encrypt_busy;
    wire encrypt_done;

    wire finalize_busy;
    wire finalize_done;

    wire [127:0] internal_ciphertext;
    wire internal_ciphertext_valid;
    wire [4:0] internal_ciphertext_length;
    wire internal_plaintext_ready;
    wire internal_ad_ready;

    assign ad_ready = (state == AD_WAIT_DONE) && internal_ad_ready;
    assign plaintext_ready = (state == ENC_WAIT_DONE) && internal_plaintext_ready;

    assign ciphertext_block = internal_ciphertext;
    assign ciphertext_valid = internal_ciphertext_valid;
    assign ciphertext_length = internal_ciphertext_length;

    ascon_initialize initialize (
        .clk(clk),
        .reset(reset),
        .start(init_start),
        .key(key),
        .nonce(nonce),
        .state_out(init_state),
        .busy(init_busy),
        .done(init_done)
    );

    ascon_associated_data associated_data (
        .clk(clk),
        .reset(reset),
        .start(ad_start),
        .state_in(init_state),
        .ad_block(ad_block),
        .ad_valid(ad_valid && state == AD_WAIT_DONE),
        .ad_last(ad_last),
        .ad_empty(ad_empty),
        .state_out(ad_state),
        .ad_ready(internal_ad_ready),
        .busy(ad_busy),
        .done(ad_done)
    );

    ascon_encrypt encrypt (
        .clk(clk),
        .reset(reset),
        .start(encrypt_start),
        .state_in(ad_state),
        .plaintext_block(plaintext_block),
        .plaintext_valid(plaintext_valid && state == ENC_WAIT_DONE),
        .plaintext_last(plaintext_last),
        .plaintext_length(plaintext_length),
        .ciphertext_block(internal_ciphertext),
        .ciphertext_valid(internal_ciphertext_valid),
        .ciphertext_length(internal_ciphertext_length),
        .state_out(encrypt_state),
        .plaintext_ready(internal_plaintext_ready),
        .busy(encrypt_busy),
        .done(encrypt_done)
    );

    ascon_finalize finalize (
        .clk(clk),
        .reset(reset),
        .start(finalize_start),
        .state_in(encrypt_state),
        .key(key),
        .tag(tag),
        .state_out(final_state),
        .busy(finalize_busy),
        .done(finalize_done)
    );

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            init_start <= 0;
            ad_start <= 0;
            encrypt_start <= 0;
            finalize_start <= 0;
            busy <= 0;
            done <= 0;
        end else begin

            init_start <= 0;
            ad_start <= 0;
            encrypt_start <= 0;
            finalize_start <= 0;

            case (state)

                IDLE: begin
                    if (start) begin
                        busy <= 1;
                        done <= 0;
                        state <= INIT_START;
                    end
                end

                INIT_START: begin
                    init_start <= 1;
                    state <= INIT_WAIT_BUSY;
                end

                INIT_WAIT_BUSY: begin
                    if (init_busy)
                        state <= INIT_WAIT_DONE;
                end

                INIT_WAIT_DONE: begin
                    if (init_done)
                        state <= AD_START;
                end

                AD_START: begin
                    ad_start <= 1;
                    state <= AD_WAIT_BUSY;
                end

                AD_WAIT_BUSY: begin
                    if (ad_done)
                        state <= ENC_START;
                    else if (ad_busy)
                        state <= AD_WAIT_DONE;
                end

                AD_WAIT_DONE: begin
                    if (ad_done)
                        state <= ENC_START;
                end

                ENC_START: begin
                    encrypt_start <= 1;
                    state <= ENC_WAIT_BUSY;
                end

                ENC_WAIT_BUSY: begin
                    if (encrypt_busy)
                        state <= ENC_WAIT_DONE;
                end

                ENC_WAIT_DONE: begin
                    if (encrypt_done)
                        state <= FINAL_START;
                end

                FINAL_START: begin
                    finalize_start <= 1;
                    state <= FINAL_WAIT_BUSY;
                end

                FINAL_WAIT_BUSY: begin
                    if (finalize_busy)
                        state <= FINAL_WAIT_DONE;
                end

                FINAL_WAIT_DONE: begin
                    if (finalize_done) begin
                        busy <= 0;
                        done <= 1;
                        state <= IDLE;
                    end
                end

                default: begin
                    state <= IDLE;
                end

            endcase
        end
    end

endmodule
