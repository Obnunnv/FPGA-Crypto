`timescale 1ns / 1ps


module ascon_linear(
    input wire [63:0] x0, x1, x2, x3, x4,
    
    output wire [63:0] y0, y1, y2, y3, y4
    );
    
    
   wire [63:0] x0_r19, x0_r28;
   wire [63:0] x1_r61, x1_r39;
   wire [63:0] x2_r1, x2_r6;
   wire [63:0] x3_r10, x3_r17;
   wire [63:0] x4_r7, x4_r41;
   
    rotr64 #(.ROT(19)) r0a (.data_in(x0), .data_out(x0_r19));
    rotr64 #(.ROT(28)) r0b (.data_in(x0), .data_out(x0_r28));

    rotr64 #(.ROT(61)) r1a (.data_in(x1), .data_out(x1_r61));
    rotr64 #(.ROT(39)) r1b (.data_in(x1), .data_out(x1_r39));

    rotr64 #(.ROT(1)) r2a (.data_in(x2), .data_out(x2_r1));
    rotr64 #(.ROT(6)) r2b (.data_in(x2), .data_out(x2_r6));

    rotr64 #(.ROT(10)) r3a (.data_in(x3), .data_out(x3_r10));
    rotr64 #(.ROT(17)) r3b (.data_in(x3), .data_out(x3_r17));

    rotr64 #(.ROT(7)) r4a (.data_in(x4), .data_out(x4_r7));
    rotr64 #(.ROT(41)) r4b (.data_in(x4), .data_out(x4_r41));
    
    assign y0 = x0 ^ x0_r19 ^ x0_r28;
    assign y1 = x1 ^ x1_r61 ^ x1_r39;
    assign y2 = x2 ^ x2_r1  ^ x2_r6;
    assign y3 = x3 ^ x3_r10 ^ x3_r17;
    assign y4 = x4 ^ x4_r7  ^ x4_r41;
    
    
endmodule
