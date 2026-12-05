`timescale 1ns / 1ps


module ascon_sbox(
    input wire [63:0] x0, x1, x2, x3, x4,
    output wire [63:0] y0, y1, y2, y3, y4
    );
    wire [63:0] t0, t1, t2, t3, t4;
    
    assign t0 = x0 ^ x4;
    assign t1 = x1;
    assign t2 = x2 ^ x1;
    assign t3 = x3;
    assign t4 = x4 ^ x3;
    
    wire [63:0] u0, u1, u2, u3, u4;
    
    assign u0 = t0 ^ (~t1 & t2);
    assign u1 = t1 ^ (~t2 & t3);
    assign u2 = t2 ^ (~t3 & t4);
    assign u3 = t3 ^ (~t4 & t0);
    assign u4 = t4 ^ (~t0 & t1);
    
    assign y0 = u0 ^ u4;
    assign y1 = u1 ^ u0;
    assign y2 = ~u2;
    assign y3 = u3 ^ u2;
    assign y4 = u4;
endmodule
