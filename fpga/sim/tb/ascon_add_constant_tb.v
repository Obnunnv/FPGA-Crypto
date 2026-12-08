`timescale 1ns / 1ps

module ascon_add_constant_tb;

reg [319:0] state_in;
reg [7:0] round_constant;

wire [319:0] state_out;

ascon_add_constant uut (
    .state_in(state_in),
    .round_constant(round_constant),
    .state_out(state_out)
);

initial begin

    state_in = {
        64'h1111111111111111,
        64'h2222222222222222,
        64'h3333333333333333,
        64'h4444444444444444,
        64'h5555555555555555
    };

    round_constant = 8'hF0;

    #10;

    $display("ASCON Round Constant Test:");
    $display("Original x2: %h", state_in[191:128]);
    $display("Modified x2: %h", state_out[191:128]);

    $display("Original state: %h", state_in);
    $display("Modified state: %h", state_out);

    $finish;

end

endmodule
