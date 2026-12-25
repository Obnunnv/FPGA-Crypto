`timescale 1ns / 1ps

module ascon_associated_data_tb;

    reg clk;
    reg reset;
    reg start;

    reg [319:0] state_in;
    reg [127:0] ad_block;
    reg ad_valid;
    reg ad_last;
    reg ad_empty;

    wire [319:0] state_out;
    wire ad_ready;
    wire busy;
    wire done;

    ascon_associated_data uut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .state_in(state_in),
        .ad_block(ad_block),
        .ad_valid(ad_valid),
        .ad_last(ad_last),
        .ad_empty(ad_empty),
        .state_out(state_out),
        .ad_ready(ad_ready),
        .busy(busy),
        .done(done)
    );

    always #5 clk = ~clk;

    initial begin
        clk = 0;
        reset = 1;
        start = 0;

        state_in = 320'h0123456789ABCDEFFEDCBA9876543210AAAAAAAAAAAAAAAA55555555555555550000000000000001;
        ad_block = 128'h112233445566778899AABBCCDDEEFF01;

        ad_valid = 0;
        ad_last = 0;
        ad_empty = 0;

        #20;
        reset = 0;

        $display("Testing empty associated data");

        @(negedge clk);
        ad_empty = 1;
        start = 1;

        @(negedge clk);
        start = 0;

        wait(done);

        $display("Empty AD output: %h", state_out);
        $display("Expected output: %h", state_in ^ 320'd1);

        if (state_out == (state_in ^ 320'd1))
            $display("Empty AD test PASSED");
        else
            $display("Empty AD test FAILED");

        @(negedge clk);
        ad_empty = 0;
        start = 1;

        @(negedge clk);
        start = 0;

        wait(ad_ready);

        @(negedge clk);
        ad_valid = 1;
        ad_last = 1;

        @(negedge clk);
        ad_valid = 0;
        ad_last = 0;

        wait(done);

        $display("Single-block AD output: %h", state_out);
        $display("Busy: %b", busy);
        $display("Done: %b", done);

        $display("Associated data tests completed");

        #20;
        $finish;
    end

endmodule
