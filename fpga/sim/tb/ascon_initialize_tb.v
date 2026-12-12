`timescale 1ns / 1ps

module ascon_initialize_tb;

    reg clk = 0;
    reg reset = 1;
    reg start = 0;

    reg [127:0] key;
    reg [127:0] nonce;

    wire [319:0] state_out;
    wire busy;
    wire done;

    always #5 clk = ~clk;

    ascon_initialize uut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .key(key),
        .nonce(nonce),
        .state_out(state_out),
        .busy(busy),
        .done(done)
    );

    initial begin

        key = 128'h000102030405060708090A0B0C0D0E0F;
        nonce = 128'h101112131415161718191A1B1C1D1E1F;

        #20;
        reset = 0;

        #10;
        start = 1;

        #10;
        start = 0;

        wait(done);

        $display("ASCON Initialization Test:");
        $display("Output State: %h", state_out);
        $display("Busy: %b", busy);
        $display("Done: %b", done);

        #20;
        $finish;

    end

    initial begin
        #1000;
        $display("ERROR: Simulation timed out.");
        $finish;
    end

endmodule
