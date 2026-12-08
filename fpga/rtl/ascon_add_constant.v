`timescale 1ns / 1ps



module ascon_add_constant(
    input wire [319:0] state_in,
    input wire [7:0] round_constant,
    output wire [319:0] state_out
    );
    
 assign state_out = { 
    state_in [319:136],
    state_in [135:128] ^ round_constant,
    state_in [127:0]
 };
endmodule
