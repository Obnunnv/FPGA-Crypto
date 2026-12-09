`timescale 1ns / 1ps


module ascon_round(
    input wire [63:0] x0, x1, x2, x3, x4,
    input wire [7:0] round_constant,
    
    output wire [63:0] y0, y1, y2, y3, y4
    );
    
    wire [319:0] state_after_rc;
    wire [63:0] rc_x0, rc_x1, rc_x2, rc_x3, rc_x4;
    wire [63:0] sb_x0, sb_x1, sb_x2, sb_x3, sb_x4;
    
    ascon_add_constant rc (
        .state_in({x0, x1, x2, x3, x4}),
        .round_constant(round_constant),
        .state_out(state_after_rc)
    );
    
    assign rc_x0 = state_after_rc[319:256];
    assign rc_x1 = state_after_rc[255:192];
    assign rc_x2 = state_after_rc[191:128];
    assign rc_x3 = state_after_rc[127:64];
    assign rc_x4 = state_after_rc[63:0];
        
    ascon_sbox sb (
        .x0(rc_x0), .x1(rc_x1), .x2(rc_x2),
        .x3(rc_x3), .x4(rc_x4),

        .y0(sb_x0), .y1(sb_x1), .y2(sb_x2),
        .y3(sb_x3), .y4(sb_x4)
        );
        
    ascon_linear lin (
    .x0(sb_x0), .x1(sb_x1), .x2(sb_x2),
    .x3(sb_x3), .x4(sb_x4),

    .y0(y0), .y1(y1), .y2(y2),
    .y3(y3), .y4(y4)
);      
endmodule
