`timescale 1ns / 1ps

module ascon_finalize(
    input wire clk,
    input wire reset,
    input wire start,
    input wire [319:0] state_in,
    input wire [127:0] key,
    output reg [127:0] tag,
    output reg [319:0] state_out,
    output reg busy,
    output reg done
);

    reg [2:0] state;
    reg [319:0] perm_input;
    reg [127:0] key_reg;
    reg perm_start;

    wire [319:0] perm_state_out;
    wire perm_busy;
    wire perm_done;

    localparam IDLE = 3'd0;
    localparam WAIT_BUSY = 3'd1;
    localparam WAIT_DONE = 3'd2;

    ascon_permutation #(
        .ROUNDS(12)
    ) permutation (
        .clk(clk),
        .reset(reset),
        .start(perm_start),
        .state_in(perm_input),
        .state_out(perm_state_out),
        .busy(perm_busy),
        .done(perm_done)
    );

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            perm_start <= 0;
            perm_input <= 0;
            key_reg <= 0;
            tag <= 0;
            state_out <= 0;
            busy <= 0;
            done <= 0;
        end else begin
            perm_start <= 0;

            case (state)

                IDLE: begin
                    if (start) begin
                        key_reg <= key;

                        perm_input <= {
                            state_in[319:192],
                            state_in[191:128] ^ key[127:64],
                            state_in[127:64] ^ key[63:0],
                            state_in[63:0]
                        };

                        perm_start <= 1;
                        busy <= 1;
                        done <= 0;
                        state <= WAIT_BUSY;
                    end
                end

                WAIT_BUSY: begin
                    if (perm_busy) begin
                        state <= WAIT_DONE;
                    end
                end

                WAIT_DONE: begin
                    if (perm_done) begin
                        state_out <= perm_state_out;
                        tag <= perm_state_out[127:0] ^ key_reg;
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
