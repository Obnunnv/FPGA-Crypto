`timescale 1ns / 1ps


module ascon_associated_data(
    input wire clk,
    input wire reset,
    input wire start,
    
    input wire [319:0] state_in,
    input wire [127:0] ad_block,
    input wire ad_valid,
    input wire ad_last,
    
    output reg [319:0] state_out,
    output reg ad_ready,
    output reg busy,
    output reg done
    );
    
    reg [319:0] state_reg;
    reg [1:0] ad_state;
    
    localparam IDLE = 2'd0;
    localparam ABSORB = 2'd1;
    localparam PERMUTE = 2'd2;
    localparam COMPLETE = 2'd3;
    
    reg perm_start;
    
    wire perm_bust;
    wire perm_done;
    wire [319:0] perm_state_out;
    
    ascon_permutation #(
        .ROUNDS(8)
     ) permutation (
        .clk(clk),
        .reset(reset),
        .start(perm_start),
        .state_in(state_reg),
        .state_out(perm_state_out),
        .busy(perm_busy),
        .done(perm_done)
     );
   
   
   always @(posedge clk or posedge reset) begin
    if (reset) begin
        ad_state <= IDLE;
        state_reg <= 320'b0;
        state_out <= 320'b0;
        perm_start <= 1'b0;
        ad_ready <= 1'b0;
        busy <= 1'b0;
        done <= 1'b0;
     end
     else begin
        case (ad_state)
        
            IDLE: begin
                perm_start <= 1'b0;
                ad_ready <= 1'b1;
                
                if (start) begin
                    state_reg <= state_in;
                    busy <= 1'b1;
                    done <= 1'b0;
                    ad_state <= ABSORB;
            end
         endcase
      end
   end
 
      
endmodule
