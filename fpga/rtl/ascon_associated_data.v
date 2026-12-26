`timescale 1ns / 1ps

module ascon_associated_data(
    input wire clk,
    input wire reset,
    input wire start,
    input wire [319:0] state_in,
    input wire [127:0] ad_block,
    input wire ad_valid,
    input wire ad_last,
    input wire ad_empty,
    output reg [319:0] state_out,
    output wire ad_ready,
    output reg busy,
    output reg done
);

    localparam IDLE = 3'd0;
    localparam WAIT_BLOCK = 3'd1;
    localparam WAIT_BUSY = 3'd2;
    localparam WAIT_DONE = 3'd3;

    reg [2:0] state;
    reg [319:0] state_reg;
    reg [319:0] perm_input;
    reg perm_start;
    reg ad_last_reg;

    wire [319:0] perm_state_out;
    wire perm_busy;
    wire perm_done;

    assign ad_ready = (state == WAIT_BLOCK);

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

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            state_reg <= 0;
            perm_input <= 0;
            perm_start <= 0;
            ad_last_reg <= 0;
            state_out <= 0;
            busy <= 0;
            done <= 0;
        end else begin
            perm_start <= 0;
            done <= 0;

            case (state)

                IDLE: begin
                    if (start) begin
                        busy <= 1;

                        if (ad_empty) begin
                            state_out <= state_in ^ {256'd0, 64'h8000000000000000};
                            busy <= 0;
                            done <= 1;
                            state <= IDLE;
                        end else begin
                            state_reg <= state_in;
                            state <= WAIT_BLOCK;
                        end
                    end
                end

                WAIT_BLOCK: begin
                    if (ad_valid) begin
                        perm_input <= {
                            state_reg[319:256] ^ ad_block[63:0],
                            state_reg[255:192] ^ ad_block[127:64],
                            state_reg[191:0]
                        };

                        ad_last_reg <= ad_last;
                        perm_start <= 1;
                        state <= WAIT_BUSY;
                    end
                end

                WAIT_BUSY: begin
                    if (perm_busy)
                        state <= WAIT_DONE;
                end

                WAIT_DONE: begin
                    if (perm_done) begin
                        if (ad_last_reg) begin
                            state_out <= perm_state_out ^ {256'd0, 64'h8000000000000000};
                            busy <= 0;
                            done <= 1;
                            state <= IDLE;
                        end else begin
                            state_reg <= perm_state_out;
                            state <= WAIT_BLOCK;
                        end
                    end
                end

                default: begin
                    state <= IDLE;
                    busy <= 0;
                    done <= 0;
                end

            endcase
        end
    end

endmodule
