`timescale 1ns / 1ps



module rotr64 #(
    parameter ROT = 1
)(
    input wire [63:0] data_in,
    output wire [63:0] data_out
   );
   
    assign data_out = (data_in >> ROT) | 
                      (data_in << (64 - ROT));
endmodule
