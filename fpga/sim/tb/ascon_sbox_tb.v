`timescale 1ns / 1ps

module ascon_sbox_tb;
    
    reg [63:0] x0, x1, x2, x3, x4;
    wire [63:0] y0, y1, y2, y3, y4;
    
    ascon_sbox uut (
        .x0(x0), .x1(x1), .x2(x2), .x3(x3), .x4(x4),
        .y0(y0), .y1(y1), .y2(y2), .y3(y3), .y4(y4)
    );
    
    initial begin
    x0 = 64'h0123456789ABCDEF;
    x1 = 64'hFEDCBA9876543210;
    x2 = 64'hAAAAAAAAAAAAAAAA;
    x3 = 64'h5555555555555555;
    x4 = 64'h0000000000000000;

    #10;
    
    $display("S-box outputs:");
    $display("y0 = %h", y0);
    $display("y1 = %h", y1);
    $display("y2 = %h", y2);
    $display("y3 = %h", y3);
    $display("y4 = %h", y4);    

end
endmodule
