`timescale 1ns / 1ps

module ascon_finalize_tb;

    reg clk;
    reg reset;
    reg start;
    reg [319:0] state_in;
    reg [127:0] key;

    wire [127:0] tag;
    wire [319:0] state_out;
    wire busy;
    wire done;

    ascon_finalize uut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .state_in(state_in),
        .key(key),
        .tag(tag),
        .state_out(state_out),
        .busy(busy),
        .done(done)
    );

    always #5 clk = ~clk;

    initial begin
        clk = 0;
        reset = 1;
        start = 0;

        state_in = 320'h0123456789ABCDEF_FEDCBA9876543210_AAAAAAAAAAAAAAAA_5555555555555555_0000000000000001;
        key = 128'h000102030405060708090A0B0C0D0E0F;

        #20;
        reset = 0;

        #10;
        start = 1;

        #10;
        start = 0;

        wait(done == 1);

        #10;

        $display("Finalization completed");
        $display("Authentication tag: %032h", tag);
        $display("Final state: %080h", state_out);
        $display("Busy: %b", busy);
        $display("Done: %b", done);

        if (tag !== (state_out[127:0] ^ key)) begin
            $display("Tag output test FAILED");
        end else begin
            $display("Tag output test PASSED");
        end

        $finish;
    end

    initial begin
        #10000;
        $display("TIMEOUT: Finalization did not complete");
        $finish;
    end

endmodule
