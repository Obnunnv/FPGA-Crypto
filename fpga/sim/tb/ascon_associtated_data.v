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
    output reg ad_ready,
    output reg busy,
    output reg done
);

   
    reg [319:0] state_reg;
    reg [319:0] perm_input;

    reg [2:0] ad_state;
    reg perm_start;
    reg last_block;


    wire perm_busy;
    wire perm_done;
    wire [319:0] perm_state_out;

   
    localparam IDLE       = 3'd0;
    localparam WAIT_AD    = 3'd1;
    localparam START_PERM = 3'd2;
    localparam WAIT_BUSY  = 3'd3;
    localparam WAIT_DONE  = 3'd4;

   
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


    always @(posedge clk or posedge reset) begin

        if (reset) begin
            ad_state <= IDLE;
            state_reg <= 320'b0;
            perm_input <= 320'b0;

            perm_start <= 1'b0;
            last_block <= 1'b0;

            state_out <= 320'b0;
            ad_ready <= 1'b0;
            busy <= 1'b0;
            done <= 1'b0;
        end

        else begin

            case (ad_state)

     
                IDLE: begin
                    perm_start <= 1'b0;
                    ad_ready <= 1'b0;

                    if (start) begin
                        state_reg <= state_in;
                        busy <= 1'b1;
                        done <= 1'b0;

                        if (ad_empty) begin
                            state_out <= {
                                state_in[319:64],
                                state_in[63:0] ^
                                64'h8000000000000000
                            };

                            busy <= 1'b0;
                            done <= 1'b1;
                        end

                        else begin
                            ad_state <= WAIT_AD;
                        end
                    end
                end

     
                WAIT_AD: begin
                    ad_ready <= 1'b1;

                    if (ad_valid) begin
                        ad_ready <= 1'b0;

                        perm_input <= {
                            state_reg[319:192] ^ ad_block,
                            state_reg[191:0]
                        };

                        last_block <= ad_last;
                        ad_state <= START_PERM;
                    end
                end

             
                START_PERM: begin
                    perm_start <= 1'b1;
                    ad_state <= WAIT_BUSY;
                end

            
                WAIT_BUSY: begin
                    perm_start <= 1'b0;

                    if (perm_busy)
                        ad_state <= WAIT_DONE;
                end

                
                WAIT_DONE: begin

                    if (perm_done) begin

                        state_reg <= perm_state_out;

                        if (last_block) begin

                            state_out <= {
                                perm_state_out[319:64],
                                perm_state_out[63:0] ^
                                64'h8000000000000000
                            };

                            busy <= 1'b0;
                            done <= 1'b1;
                            ad_state <= IDLE;

                        end

                        else begin
                            ad_state <= WAIT_AD;
                        end
                    end
                end

                default: begin
                    ad_state <= IDLE;
                end

            endcase
        end
    end

endmodule
