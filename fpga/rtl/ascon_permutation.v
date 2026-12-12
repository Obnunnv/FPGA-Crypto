`timescale 1ns / 1ps


module ascon_permutation #(
    parameter ROUNDS = 12
   
)(
    input wire clk,
    input wire reset,
    input wire start,
    
    input wire [319:0] state_in,
    output reg [319:0] state_out,
    
    output reg busy,
    output reg done

    );
    
    reg [319:0] state_reg;
    
    reg [3:0] round_counter;
    reg [7:0] round_constant;
    
    
    wire [63:0] round_x0, round_x1, round_x2, round_x3, round_x4;
    wire [63:0] round_y0, round_y1, round_y2, round_y3, round_y4;
    wire [3:0] constant_index;
    
  
assign round_x0 = state_reg[319:256];
assign round_x1 = state_reg[255:192];
assign round_x2 = state_reg[191:128];
assign round_x3 = state_reg[127:64];
assign round_x4 = state_reg[63:0];


ascon_round round_unit (
    .x0(round_x0),
    .x1(round_x1),
    .x2(round_x2),
    .x3(round_x3),
    .x4(round_x4),
    .round_constant(round_constant),

    .y0(round_y0),
    .y1(round_y1),
    .y2(round_y2),
    .y3(round_y3),
    .y4(round_y4)
);

assign constant_index = round_counter + (ROUNDS == 6 ? 4'd6 : 4'd0);

always @(*) begin
    case (constant_index)
        4'd0:  round_constant = 8'hF0;
        4'd1:  round_constant = 8'hE1;
        4'd2:  round_constant = 8'hD2;
        4'd3:  round_constant = 8'hC3;
        4'd4:  round_constant = 8'hB4;
        4'd5:  round_constant = 8'hA5;
        4'd6:  round_constant = 8'h96;
        4'd7:  round_constant = 8'h87;
        4'd8:  round_constant = 8'h78;
        4'd9:  round_constant = 8'h69;
        4'd10: round_constant = 8'h5A;
        4'd11: round_constant = 8'h4B;
        default: round_constant = 8'h00;
    endcase
end

always @(posedge clk or posedge reset) begin
    if (reset) begin
        state_reg <= 320'b0;
        state_out <= 320'b0;
        round_counter <= 4'd0;
        busy <= 1'b0;
        done <= 1'b0;
     end
     else begin
        if (start && !busy) begin
            state_reg <= state_in;
            round_counter <= 4'd0;
            busy <= 1'b1;
            done <= 1'b0;
        end
        else if (busy) begin
            state_reg <= {
                round_y0, round_y1, round_y2, round_y3, round_y4
            };
            
            if (round_counter == ROUNDS - 1) begin
                state_out <= {
                    round_y0, round_y1, round_y2, round_y3, round_y4
            };
            
            busy <= 1'b0;
            done <= 1'b1;
            
         end
         else begin 
             round_counter <= round_counter + 1'b1;
         end
      end
   end
end
         
                         
         
endmodule
