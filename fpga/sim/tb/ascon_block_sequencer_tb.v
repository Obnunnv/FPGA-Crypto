`timescale 1ns / 1ps

module ascon_block_sequencer_tb;

    reg clk = 0;
    reg reset = 1;

    reg packet_valid = 0;
    reg [15:0] packet_ad_length = 3;
    reg [15:0] packet_plaintext_length = 5;
    reg [127:0] packet_key = 128'h000102030405060708090A0B0C0D0E0F;
    reg [127:0] packet_nonce = 128'h101112131415161718191A1B1C1D1E1F;

    reg [2047:0] packet_ad_buffer = 0;
    reg [2047:0] packet_plaintext_buffer = 0;

    wire engine_start;
    wire [127:0] engine_key;
    wire [127:0] engine_nonce;

    wire [127:0] engine_ad_block;
    wire engine_ad_valid;
    wire engine_ad_last;
    wire engine_ad_empty;
    reg engine_ad_ready = 1;

    wire [127:0] engine_plaintext_block;
    wire engine_plaintext_valid;
    wire engine_plaintext_last;
    wire [4:0] engine_plaintext_length;
    reg engine_plaintext_ready = 1;

    reg [127:0] ciphertext_block = 0;
    reg ciphertext_valid = 0;
    reg [4:0] ciphertext_length = 0;

    reg engine_busy = 0;
    reg engine_done = 0;

    wire busy;
    wire done;

    integer ad_count = 0;
    integer pt_count = 0;

    ascon_block_sequencer dut (
        .clk(clk),
        .reset(reset),
        .packet_valid(packet_valid),
        .packet_ad_length(packet_ad_length),
        .packet_plaintext_length(packet_plaintext_length),
        .packet_key(packet_key),
        .packet_nonce(packet_nonce),
        .packet_ad_buffer(packet_ad_buffer),
        .packet_plaintext_buffer(packet_plaintext_buffer),
        .engine_start(engine_start),
        .engine_key(engine_key),
        .engine_nonce(engine_nonce),
        .engine_ad_block(engine_ad_block),
        .engine_ad_valid(engine_ad_valid),
        .engine_ad_last(engine_ad_last),
        .engine_ad_empty(engine_ad_empty),
        .engine_ad_ready(engine_ad_ready),
        .engine_plaintext_block(engine_plaintext_block),
        .engine_plaintext_valid(engine_plaintext_valid),
        .engine_plaintext_last(engine_plaintext_last),
        .engine_plaintext_length(engine_plaintext_length),
        .engine_plaintext_ready(engine_plaintext_ready),
        .ciphertext_block(ciphertext_block),
        .ciphertext_valid(ciphertext_valid),
        .ciphertext_length(ciphertext_length),
        .engine_busy(engine_busy),
        .engine_done(engine_done),
        .busy(busy),
        .done(done)
    );

    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (engine_ad_valid && engine_ad_ready) begin
            ad_count <= ad_count + 1;

            $display("AD block %0d: %h Last: %b",
                ad_count, engine_ad_block, engine_ad_last);
        end

        if (engine_plaintext_valid && engine_plaintext_ready) begin
            pt_count <= pt_count + 1;

            $display("Plaintext block %0d: %h Length: %0d Last: %b",
                pt_count,
                engine_plaintext_block,
                engine_plaintext_length,
                engine_plaintext_last);
        end
    end

    initial begin

        repeat (3) @(negedge clk);
        reset = 0;

        packet_ad_buffer[7:0] = 8'hAA;
        packet_ad_buffer[15:8] = 8'hBB;
        packet_ad_buffer[23:16] = 8'hCC;

        packet_plaintext_buffer[7:0] = 8'h11;
        packet_plaintext_buffer[15:8] = 8'h22;
        packet_plaintext_buffer[23:16] = 8'h33;
        packet_plaintext_buffer[31:24] = 8'h44;
        packet_plaintext_buffer[39:32] = 8'h55;

        @(negedge clk);
        packet_valid = 1;

        @(negedge clk);
        packet_valid = 0;

        wait(ad_count == 1);
        wait(pt_count == 1);

        if (engine_key !== 128'h000102030405060708090A0B0C0D0E0F)
            $fatal(1, "Key mismatch");

        if (engine_nonce !== 128'h101112131415161718191A1B1C1D1E1F)
            $fatal(1, "Nonce mismatch");

        if (engine_ad_empty !== 0)
            $fatal(1, "AD empty signal incorrect");

        if (ad_count != 1)
            $fatal(1, "Incorrect AD block count");

        if (pt_count != 1)
            $fatal(1, "Incorrect plaintext block count");

        if (engine_ad_block !== 128'h00000000000000000000000000CCBBAA)
            $fatal(1, "AD block generation mismatch");

        if (engine_plaintext_block !== 128'h0000000000000000000000005544332211)
            $fatal(1, "Plaintext block generation mismatch");

        if (engine_plaintext_length !== 5)
            $fatal(1, "Plaintext length mismatch");

        wait(dut.state == 4'd5);

        @(negedge clk);
        engine_done = 1;

        @(negedge clk);
        engine_done = 0;

        wait(done);

        $display("BLOCK SEQUENCER TEST PASSED");

        $finish;

    end

    initial begin
        #10000;
        $fatal(1, "Testbench timeout");
    end

endmodule
