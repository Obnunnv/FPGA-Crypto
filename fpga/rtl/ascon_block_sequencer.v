```verilog
`timescale 1ns / 1ps

module ascon_block_sequencer #(
    parameter MAX_DATA_BYTES = 256
)(
    input wire clk,
    input wire reset,

    input wire packet_valid,
    input wire [15:0] packet_ad_length,
    input wire [15:0] packet_plaintext_length,
    input wire [127:0] packet_key,
    input wire [127:0] packet_nonce,
    input wire [MAX_DATA_BYTES*8-1:0] packet_ad_buffer,
    input wire [MAX_DATA_BYTES*8-1:0] packet_plaintext_buffer,

    output wire engine_start,
    output reg [127:0] engine_key,
    output reg [127:0] engine_nonce,

    output reg [127:0] engine_ad_block,
    output wire engine_ad_valid,
    output wire engine_ad_last,
    output wire engine_ad_empty,
    input wire engine_ad_ready,

    output reg [127:0] engine_plaintext_block,
    output wire engine_plaintext_valid,
    output wire engine_plaintext_last,
    output reg [4:0] engine_plaintext_length,
    input wire engine_plaintext_ready,

    input wire [127:0] ciphertext_block,
    input wire ciphertext_valid,
    input wire [4:0] ciphertext_length,

    input wire engine_busy,
    input wire engine_done,

    output reg busy,
    output reg done
);

    localparam IDLE = 4'd0;
    localparam START_ENGINE = 4'd1;
    localparam SEND_AD = 4'd2;
    localparam WAIT_PLAINTEXT = 4'd3;
    localparam SEND_PLAINTEXT = 4'd4;
    localparam WAIT_DONE = 4'd5;

    reg [3:0] state;

    reg [15:0] ad_length;
    reg [15:0] plaintext_length;

    reg [MAX_DATA_BYTES*8-1:0] ad_buffer;
    reg [MAX_DATA_BYTES*8-1:0] plaintext_buffer;

    reg [15:0] block_index;

    integer i_ad;
    integer index_ad;
    integer i_pt;
    integer index_pt;

    assign engine_start = (state == START_ENGINE);

    assign engine_ad_empty = (ad_length == 0);
    assign engine_ad_valid = (state == SEND_AD);
    assign engine_ad_last =
        (block_index == (ad_length / 16));

    assign engine_plaintext_valid = (state == SEND_PLAINTEXT);
    assign engine_plaintext_last =
        (block_index == (plaintext_length / 16));

    always @(*) begin
        engine_ad_block = 0;

        for (i_ad = 0; i_ad < 16; i_ad = i_ad + 1) begin
            index_ad = block_index * 16 + i_ad;

            if (index_ad < ad_length)
                engine_ad_block[i_ad*8 +: 8] =
                    ad_buffer[index_ad*8 +: 8];
            else if (index_ad == ad_length)
                engine_ad_block[i_ad*8 +: 8] = 8'h01;
        end
    end

    always @(*) begin
        engine_plaintext_block = 0;

        for (i_pt = 0; i_pt < 16; i_pt = i_pt + 1) begin
            index_pt = block_index * 16 + i_pt;

            if (index_pt < plaintext_length)
                engine_plaintext_block[i_pt*8 +: 8] =
                    plaintext_buffer[index_pt*8 +: 8];
        end

        if (block_index < (plaintext_length / 16))
            engine_plaintext_length = 5'd16;
        else
            engine_plaintext_length = plaintext_length % 16;
    end

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            ad_length <= 0;
            plaintext_length <= 0;
            ad_buffer <= 0;
            plaintext_buffer <= 0;
            engine_key <= 0;
            engine_nonce <= 0;
            block_index <= 0;
            busy <= 0;
            done <= 0;
        end else begin

            done <= 0;

            case (state)

                IDLE: begin
                    if (packet_valid) begin
                        ad_length <= packet_ad_length;
                        plaintext_length <= packet_plaintext_length;
                        ad_buffer <= packet_ad_buffer;
                        plaintext_buffer <= packet_plaintext_buffer;
                        engine_key <= packet_key;
                        engine_nonce <= packet_nonce;

                        block_index <= 0;
                        busy <= 1;
                        state <= START_ENGINE;
                    end
                end

                START_ENGINE: begin
                    if (ad_length != 0)
                        state <= SEND_AD;
                    else
                        state <= WAIT_PLAINTEXT;
                end

                SEND_AD: begin
                    if (engine_ad_ready) begin
                        if (engine_ad_last) begin
                            block_index <= 0;
                            state <= WAIT_PLAINTEXT;
                        end else begin
                            block_index <= block_index + 1'b1;
                        end
                    end
                end

                WAIT_PLAINTEXT: begin
                    if (engine_plaintext_ready) begin
                        block_index <= 0;
                        state <= SEND_PLAINTEXT;
                    end
                end

                SEND_PLAINTEXT: begin
                    if (engine_done) begin
                        state <= WAIT_DONE;
                    end else if (engine_plaintext_ready) begin
                        if (engine_plaintext_last)
                            state <= WAIT_DONE;
                        else
                            block_index <= block_index + 1'b1;
                    end
                end

                WAIT_DONE: begin
                    if (engine_done) begin
                        busy <= 0;
                        done <= 1;
                        state <= IDLE;
                    end
                end

                default: state <= IDLE;

            endcase
        end
    end

endmodule
```
