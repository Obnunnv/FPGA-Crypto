/*

Not used

`timescale 1ns / 1ps



module ascon_diffusion(
    input wire [319:0] state_in,
    output wire [319:0] state_out
);
    
    wire [63:0] x0, x1, x2, x3, x4;
    wire [63:0] y0, y1, y2, y3, y4;
    
    assign x0 = state_in[319:256];
    assign x1 = state_in[255:192];
    assign x2 = state_in[191:128];
    assign x3 = state_in[127:64];
    assign x4 = state_in[63:0];
    
    wire [63:0] x0_r19, x0_r28;   
    wire [63:0] x1_r61, x1_r39;
    wire [63:0] x2_r1, x2_r6;
    wire [63:0] x3_r10, x3_r17;
    wire [63:0] x4_r7, x4_r41;
    
    rotr64 #(.ROT(19)) r0a (x0, x0_r19);
    rotr64 #(.ROT(28)) r0b (x0, x0_r28);
    
    rotr64 #(.ROT(61)) r1a (x1, x1_r61);
    rotr64 #(.ROT(39)) r1b (x1, x1_r39);
    
    rotr64 #(.ROT(1)) r2a (x2, x2_r1);
    rotr64 #(.ROT(6)) r2b (x2, x2_r6);

    rotr64 #(.ROT(10)) r3a (x3, x3_r10);
    rotr64 #(.ROT(17)) r3b (x3, x3_r17);

    rotr64 #(.ROT(7)) r4a (x4, x4_r7);
    rotr64 #(.ROT(41)) r4b (x4, x4_r41);
     
    assign y0 = x0 ^ x0_r19 ^ x0_r28;
    assign y1 = x1 ^ x1_r61 ^ x1_r39;
    assign y2 = x2 ^ x2_r1  ^ x2_r6;
    assign y3 = x3 ^ x3_r10 ^ x3_r17;
    assign y4 = x4 ^ x4_r7  ^ x4_r41;
    
    assign state_out = {y0, y1, y2, y3, y4};
endmodule

*/
