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
endmodule
