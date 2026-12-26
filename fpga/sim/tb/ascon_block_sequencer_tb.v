`timescale 1ns / 1ps

module ascon_block_sequencer_tb;

    parameter MAX_DATA_BYTES = 256;

    reg clk = 0;
    reg reset = 1;

    reg packet_valid = 0;
    reg [15:0] packet_ad_length = 0;
    reg [15:0] packet_plaintext_length = 0;
    reg [127:0] packet_key = 0;
    reg [127:0] packet_nonce = 0;
    reg [MAX_DATA_BYTES*8-1:0] packet_ad_buffer = 0;
    reg [MAX_DATA_BYTES*8-1:0] packet_plaintext_buffer = 0;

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

    integer ad_seen = 0;
    integer pt_seen = 0;
    integer expected_ad_blocks;
    integer expected_pt_blocks;
    integer i;
    integer index_value;
    integer expected_byte;
    integer expected_length;

    reg checking = 0;

    always #5 clk = ~clk;

    ascon_block_sequencer #(
        .MAX_DATA_BYTES(MAX_DATA_BYTES)
    ) dut (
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

    always @(posedge clk) begin
        if (!reset && checking) begin

            if (engine_ad_valid && engine_ad_ready) begin

                for (i = 0; i < 16; i = i + 1) begin
                    index_value = ad_seen * 16 + i;

                    if (index_value < packet_ad_length)
                        expected_byte =
                            packet_ad_buffer[index_value*8 +: 8];
                    else if (index_value == packet_ad_length)
                        expected_byte = 8'h01;
                    else
                        expected_byte = 0;

                    if (engine_ad_block[i*8 +: 8] !== expected_byte[7:0])
                        $fatal(1, "AD data mismatch at block %0d byte %0d",
                            ad_seen, i);
                end

                if (engine_ad_last !==
                    (ad_seen == packet_ad_length / 16))
                    $fatal(1, "AD last flag mismatch");

                ad_seen = ad_seen + 1;
            end

            if (engine_plaintext_valid && engine_plaintext_ready) begin

                for (i = 0; i < 16; i = i + 1) begin
                    index_value = pt_seen * 16 + i;

                    if (index_value < packet_plaintext_length)
                        expected_byte =
                            packet_plaintext_buffer[index_value*8 +: 8];
                    else
                        expected_byte = 0;

                    if (engine_plaintext_block[i*8 +: 8] !==
                        expected_byte[7:0])
                        $fatal(1,
                            "Plaintext mismatch at block %0d byte %0d",
                            pt_seen, i);
                end

                if (pt_seen < packet_plaintext_length / 16)
                    expected_length = 16;
                else
                    expected_length = packet_plaintext_length % 16;

                if (engine_plaintext_length !== expected_length)
                    $fatal(1, "Plaintext length mismatch");

                if (engine_plaintext_last !==
                    (pt_seen == packet_plaintext_length / 16))
                    $fatal(1, "Plaintext last flag mismatch");

                pt_seen = pt_seen + 1;
            end
        end
    end

    task run_case;
        input integer ad_len;
        input integer pt_len;
        input integer seed;

        integer j;

        begin
            @(negedge clk);

            packet_ad_length = ad_len;
            packet_plaintext_length = pt_len;

            packet_key = 128'h000102030405060708090a0b0c0d0e0f;
            packet_nonce = 128'h101112131415161718191a1b1c1d1e1f;

            packet_ad_buffer = 0;
            packet_plaintext_buffer = 0;

            for (j = 0; j < ad_len; j = j + 1)
                packet_ad_buffer[j*8 +: 8] = (j + seed) & 8'hff;

            for (j = 0; j < pt_len; j = j + 1)
                packet_plaintext_buffer[j*8 +: 8] =
                    (j + seed + 8'h40) & 8'hff;

            ad_seen = 0;
            pt_seen = 0;

            if (ad_len == 0)
                expected_ad_blocks = 0;
            else
                expected_ad_blocks = (ad_len / 16) + 1;
            expected_pt_blocks = (pt_len / 16) + 1;

            checking = 1;
            packet_valid = 1;

            @(negedge clk);
            packet_valid = 0;

            wait (pt_seen == expected_pt_blocks);

            if (ad_seen != expected_ad_blocks)
                $fatal(1, "Incorrect AD block count: got %0d expected %0d",
                    ad_seen, expected_ad_blocks);

            @(negedge clk);
            engine_done = 1;

            @(negedge clk);
            engine_done = 0;

            wait (done == 1);

            checking = 0;

            $display(
                "CASE PASSED: AD=%0d bytes, Plaintext=%0d bytes, AD blocks=%0d, PT blocks=%0d",
                ad_len, pt_len, ad_seen, pt_seen
            );

            @(negedge clk);
        end
    endtask

    initial begin

        repeat (3) @(negedge clk);
        reset = 0;

        run_case(0, 0, 8'h10);
        run_case(16, 16, 8'h20);
        run_case(17, 17, 8'h30);
        run_case(16, 5, 8'h40);

        $display("");
        $display("ALL BLOCK SEQUENCER TESTS PASSED");

        $finish;
    end

endmodule
