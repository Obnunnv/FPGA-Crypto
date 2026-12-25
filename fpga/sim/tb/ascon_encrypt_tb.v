
`timescale 1ns / 1ps

module ascon_encrypt_tb;

    reg clk;
    reg reset;
    reg start;

    reg [319:0] state_in;
    reg [127:0] plaintext_block;
    reg plaintext_valid;
    reg plaintext_last;
    reg [4:0] plaintext_length;

    wire [127:0] ciphertext_block;
    wire ciphertext_valid;
    wire [4:0] ciphertext_length;
    wire [319:0] state_out;
    wire plaintext_ready;
    wire busy;
    wire done;

    ascon_encrypt uut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .state_in(state_in),
        .plaintext_block(plaintext_block),
        .plaintext_valid(plaintext_valid),
        .plaintext_last(plaintext_last),
        .plaintext_length(plaintext_length),
        .ciphertext_block(ciphertext_block),
        .ciphertext_valid(ciphertext_valid),
        .ciphertext_length(ciphertext_length),
        .state_out(state_out),
        .plaintext_ready(plaintext_ready),
        .busy(busy),
        .done(done)
    );

    always #5 clk = ~clk;

    initial begin
        clk = 0;
        reset = 1;
        start = 0;

        state_in = 320'h0123456789ABCDEFFEDCBA9876543210AAAAAAAAAAAAAAAA55555555555555550000000000000001;
        plaintext_block = 128'h112233445566778899AABBCCDDEEFF00;

        plaintext_valid = 0;
        plaintext_last = 0;
        plaintext_length = 0;

        #20;
        reset = 0;

        $display("Testing 5-byte final plaintext block");

        @(negedge clk);
        start = 1;

        @(negedge clk);
        start = 0;

        wait(plaintext_ready);

        @(negedge clk);
        plaintext_block = 128'h00000000000000000000000000AABBCC;
        plaintext_length = 5;
        plaintext_last = 1;
        plaintext_valid = 1;

        @(negedge clk);
        plaintext_valid = 0;

        wait(done);

        $display("Partial ciphertext: %h", ciphertext_block);
        $display("Ciphertext length: %d", ciphertext_length);
        $display("Final state: %h", state_out);

        if (ciphertext_length == 5)
            $display("Partial block test PASSED");
        else
            $display("Partial block test FAILED");

        @(negedge clk);
        plaintext_block = 128'h112233445566778899AABBCCDDEEFF00;
        plaintext_length = 16;
        plaintext_last = 0;
        start = 1;

        @(negedge clk);
        start = 0;

        wait(plaintext_ready);

        @(negedge clk);
        plaintext_valid = 1;

        @(negedge clk);
        plaintext_valid = 0;

        wait(plaintext_ready);

        @(negedge clk);
        plaintext_block = 128'b0;
        plaintext_length = 0;
        plaintext_last = 1;
        plaintext_valid = 1;

        @(negedge clk);
        plaintext_valid = 0;

        wait(done);

        $display("Full-block ciphertext test completed");
        $display("Final ciphertext length: %d", ciphertext_length);
        $display("Final state: %h", state_out);
        $display("Busy: %b", busy);
        $display("Done: %b", done);

        #20;
        $finish;
    end

endmodule
