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

    function [127:0] reverse_word_bytes;
        input [127:0] data;
        begin
            reverse_word_bytes = {
                data[71:64],
                data[79:72],
                data[87:80],
                data[95:88],
                data[103:96],
                data[111:104],
                data[119:112],
                data[127:120],
                data[7:0],
                data[15:8],
                data[23:16],
                data[31:24],
                data[39:32],
                data[47:40],
                data[55:48],
                data[63:56]
            };
        end
    endfunction

    reg [2:0] state;
    reg [319:0] perm_input;
    reg [127:0] key_reg;
    reg perm_start;

    wire [127:0] key_le;
    wire [319:0] perm_state_out;
    wire perm_busy;
    wire perm_done;

    assign key_le = reverse_word_bytes(key);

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
                        key_reg <= key_le;

                        perm_input <= {
                            state_in[319:192],
                            state_in[191:128] ^ key_le[127:64],
                            state_in[127:64] ^ key_le[63:0],
                            state_in[63:0]
                        };

                        $display("FINAL INPUT STATE: %h", state_in);
                        $display("FINAL KEY INTERNAL: %h", key_le);
                        $display("FINAL PERM INPUT: %h", {
                            state_in[319:192],
                            state_in[191:128] ^ key_le[127:64],
                            state_in[127:64] ^ key_le[63:0],
                            state_in[63:0]
                        });

                        perm_start <= 1;
                        busy <= 1;
                        done <= 0;
                        state <= WAIT_BUSY;
                    end
                end

                WAIT_BUSY: begin
                    if (perm_busy)
                        state <= WAIT_DONE;
                end

                WAIT_DONE: begin
                    if (perm_done) begin
                        $display("FINAL P12 OUTPUT: %h", perm_state_out);
                        $display("RAW TAG: %h",
                            perm_state_out[127:0] ^ key_reg);
                        $display("FINAL TAG: %h",
                            reverse_word_bytes(
                                perm_state_out[127:0] ^ key_reg
                            ));

                        state_out <= perm_state_out;
                        tag <= reverse_word_bytes(
                            perm_state_out[127:0] ^ key_reg
                        );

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
