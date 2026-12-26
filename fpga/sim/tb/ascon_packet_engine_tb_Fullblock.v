`timescale 1ns / 1ps

module ascon_packet_engine_tb;

    reg clk = 0;
    reg reset = 1;

    reg fifo_empty = 1;
    reg [7:0] fifo_data = 0;
    wire fifo_rd_en;

    wire [127:0] ciphertext_block;
    wire ciphertext_valid;
    wire [4:0] ciphertext_length;

    wire [127:0] tag;

    wire busy;
    wire done;
    wire packet_error;

    integer ciphertext_count = 0;
    integer timeout_count = 0;

    reg [255:0] captured_ciphertext = 0;
    reg [127:0] captured_tag = 0;

    always #5 clk = ~clk;

    ascon_packet_engine dut (
        .clk(clk),
        .reset(reset),
        .fifo_empty(fifo_empty),
        .fifo_data(fifo_data),
        .fifo_rd_en(fifo_rd_en),
        .ciphertext_block(ciphertext_block),
        .ciphertext_valid(ciphertext_valid),
        .ciphertext_length(ciphertext_length),
        .tag(tag),
        .busy(busy),
        .done(done),
        .packet_error(packet_error)
    );

    always @(posedge clk) begin
        if (ciphertext_valid && ciphertext_length != 0) begin
            if (ciphertext_count == 0)
                captured_ciphertext[127:0] <= ciphertext_block;
            else if (ciphertext_count == 1)
                captured_ciphertext[255:128] <= ciphertext_block;

            ciphertext_count <= ciphertext_count + 1;
        end
    end

    task send_byte;
        input [7:0] value;
        begin
            @(negedge clk);
            fifo_data = value;
            fifo_empty = 0;
            @(posedge clk);
        end
    endtask

    integer i;

    initial begin

        repeat (3) @(negedge clk);
        reset = 0;

        send_byte(8'hA5);
        send_byte(8'h5A);
        send_byte(8'h01);

        send_byte(8'h00);
        send_byte(8'h03);

        send_byte(8'h00);
        send_byte(8'h12);

        for (i = 0; i < 16; i = i + 1)
            send_byte(i);

        for (i = 0; i < 16; i = i + 1)
            send_byte(i + 8'h10);

        send_byte(8'h30);
        send_byte(8'h31);
        send_byte(8'h32);

        for (i = 0; i < 18; i = i + 1)
            send_byte(i + 8'h20);

        @(negedge clk);
        fifo_empty = 1;

        wait (busy == 1);

        while (done == 0 && timeout_count < 5000) begin
            @(posedge clk);
            timeout_count = timeout_count + 1;
        end

        if (timeout_count >= 5000)
            $fatal(1, "AEAD operation timed out");

        captured_tag = tag;

        repeat (2) @(posedge clk);

        if (packet_error)
            $fatal(1, "Packet parser reported an error");

        if (ciphertext_count != 2)
            $fatal(1, "Unexpected ciphertext block count: %d", ciphertext_count);

        if (captured_ciphertext[127:0] !== 128'hC4941DCDDAD40A1CDCC601F42BD5D066)
            $fatal(1, "First ciphertext block mismatch: %h", captured_ciphertext[127:0]);

        if (captured_ciphertext[143:128] !== 16'hF1F3)
            $fatal(1, "Final ciphertext block mismatch: %h", captured_ciphertext[143:128]);

        if (captured_tag !== 128'h7915AB4188784520AACC107FF4A82EC5)
            $fatal(1, "NIST reference tag mismatch: %h", captured_tag);

        $display("");
        $display("MULTI-BLOCK TEST PASSED");
        $display("Associated data length: 3");
        $display("Plaintext length: 18");
        $display("Ciphertext: 66D0D52BF401C6DC1C0AD4DACD1D94C4F3F1");
        $display("Authentication tag: %h", captured_tag);

        $finish;
    end

endmodule
