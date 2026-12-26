`timescale 1ns / 1ps

module ascon_encrypt(
    input wire clk,
    input wire reset,
    input wire start,
    input wire [319:0] state_in,
    input wire [127:0] plaintext_block,
    input wire plaintext_valid,
    input wire plaintext_last,
    input wire [4:0] plaintext_length,
    output reg [127:0] ciphertext_block,
    output reg ciphertext_valid,
    output reg [4:0] ciphertext_length,
    output reg [319:0] state_out,
    output reg plaintext_ready,
    output reg busy,
    output reg done
);

    reg [319:0] state_reg;
    reg [319:0] perm_input;
    reg [127:0] padded_block;
    reg [127:0] encrypted_block;

    reg [2:0] encrypt_state;
    reg perm_start;

    wire perm_busy;
    wire perm_done;
    wire [319:0] perm_state_out;

    wire [127:0] rate_plaintext;
    wire [127:0] rate_padded;
    wire [127:0] rate_ciphertext;

    integer i;

    localparam IDLE       = 3'd0;
    localparam WAIT_BLOCK = 3'd1;
    localparam START_PERM = 3'd2;
    localparam WAIT_BUSY  = 3'd3;
    localparam WAIT_DONE  = 3'd4;

    assign rate_plaintext = {
        plaintext_block[63:0],
        plaintext_block[127:64]
    };

    assign rate_padded = {
        padded_block[63:0],
        padded_block[127:64]
    };

    assign rate_ciphertext = state_reg[319:192] ^ rate_plaintext;

    ascon_permutation #(
        .ROUNDS(8)
    ) permutation (
        .clk(clk),
        .reset(reset),
        .start(perm_start),
        .state_in(perm_input),
        .state_out(perm_state_out),
        .busy(perm_busy),
        .done(perm_done)
    );

    always @(*) begin
        padded_block = 128'b0;

        for (i = 0; i < 16; i = i + 1) begin
            if (i < plaintext_length)
                padded_block[i*8 +: 8] = plaintext_block[i*8 +: 8];
            else if (i == plaintext_length)
                padded_block[i*8 +: 8] = 8'h01;
        end

        encrypted_block = {
            rate_ciphertext[63:0],
            rate_ciphertext[127:64]
        };

        for (i = 0; i < 16; i = i + 1) begin
            if (i >= plaintext_length)
                encrypted_block[i*8 +: 8] = 8'b0;
        end
    end

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state_reg <= 320'b0;
            perm_input <= 320'b0;
            perm_start <= 1'b0;
            encrypt_state <= IDLE;
            ciphertext_block <= 128'b0;
            ciphertext_valid <= 1'b0;
            ciphertext_length <= 5'b0;
            state_out <= 320'b0;
            plaintext_ready <= 1'b0;
            busy <= 1'b0;
            done <= 1'b0;
        end
        else begin
            ciphertext_valid <= 1'b0;

            case (encrypt_state)

                IDLE: begin
                    perm_start <= 1'b0;
                    plaintext_ready <= 1'b0;

                    if (start) begin
                        state_reg <= state_in;
                        busy <= 1'b1;
                        done <= 1'b0;
                        encrypt_state <= WAIT_BLOCK;

                        $display("ENCRYPT INPUT STATE: %h", state_in);
                    end
                end

                WAIT_BLOCK: begin
                    plaintext_ready <= 1'b1;

                    if (plaintext_valid) begin
                        plaintext_ready <= 1'b0;
                        ciphertext_length <= plaintext_last ? plaintext_length : 5'd16;

                        if (plaintext_last) begin
                            state_reg <= {
                                state_reg[319:192] ^ rate_padded,
                                state_reg[191:0]
                            };

                            ciphertext_block <= encrypted_block;
                            ciphertext_valid <= 1'b1;

                            state_out <= {
                                state_reg[319:192] ^ rate_padded,
                                state_reg[191:0]
                            };

                            $display("PLAINTEXT LENGTH: %d", plaintext_length);
                            $display("PADDED BLOCK:     %h", padded_block);
                            $display("PRE-FINAL STATE:  %h", {
                                state_reg[319:192] ^ rate_padded,
                                state_reg[191:0]
                            });

                            busy <= 1'b0;
                            done <= 1'b1;
                            encrypt_state <= IDLE;
                        end
                        else begin
                            ciphertext_block <= {
                                rate_ciphertext[63:0],
                                rate_ciphertext[127:64]
                            };

                            ciphertext_valid <= 1'b1;

                            perm_input <= {
                                rate_ciphertext,
                                state_reg[191:0]
                            };

                            encrypt_state <= START_PERM;
                        end
                    end
                end

                START_PERM: begin
                    perm_start <= 1'b1;
                    encrypt_state <= WAIT_BUSY;
                end

                WAIT_BUSY: begin
                    perm_start <= 1'b0;

                    if (perm_busy)
                        encrypt_state <= WAIT_DONE;
                end

                WAIT_DONE: begin
                    if (perm_done) begin
                        state_reg <= perm_state_out;
                        encrypt_state <= WAIT_BLOCK;
                    end
                end

                default: begin
                    encrypt_state <= IDLE;
                end

            endcase
        end
    end

endmodule
