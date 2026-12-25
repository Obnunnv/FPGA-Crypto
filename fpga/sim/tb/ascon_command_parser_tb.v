
`timescale 1ns / 1ps

module ascon_command_parser_tb;

    reg clk = 0;
    reg reset = 1;

    reg fifo_empty = 1;
    reg [7:0] fifo_data = 0;
    wire fifo_rd_en;

    wire [7:0] command;
    wire [15:0] ad_length;
    wire [15:0] plaintext_length;

    wire [127:0] key;
    wire [127:0] nonce;

    wire [2047:0] ad_buffer;
    wire [2047:0] plaintext_buffer;

    wire packet_valid;
    wire packet_error;

    reg [7:0] packet [0:59];
    integer i;

    ascon_command_parser #(
        .MAX_DATA_BYTES(256)
    ) dut (
        .clk(clk),
        .reset(reset),
        .fifo_empty(fifo_empty),
        .fifo_data(fifo_data),
        .fifo_rd_en(fifo_rd_en),
        .command(command),
        .ad_length(ad_length),
        .plaintext_length(plaintext_length),
        .key(key),
        .nonce(nonce),
        .ad_buffer(ad_buffer),
        .plaintext_buffer(plaintext_buffer),
        .packet_valid(packet_valid),
        .packet_error(packet_error)
    );

    always #5 clk = ~clk;

    task send_byte;
        input [7:0] value;
        begin
            @(negedge clk);
            fifo_data = value;
            fifo_empty = 0;
            @(negedge clk);
            while (!fifo_rd_en)
                @(negedge clk);
        end
    endtask

    task finish_packet;
        begin
            @(negedge clk);
            fifo_empty = 1;
            fifo_data = 0;
        end
    endtask

    initial begin

        repeat (3) @(negedge clk);
        reset = 0;

        packet[0] = 8'hA5;
        packet[1] = 8'h5A;
        packet[2] = 8'h01;
        packet[3] = 8'h00;
        packet[4] = 8'h03;
        packet[5] = 8'h00;
        packet[6] = 8'h05;

        for (i = 0; i < 16; i = i + 1)
            packet[7+i] = i;

        for (i = 0; i < 16; i = i + 1)
            packet[23+i] = i + 8'h10;

        packet[39] = 8'hAA;
        packet[40] = 8'hBB;
        packet[41] = 8'hCC;

        packet[42] = 8'h11;
        packet[43] = 8'h22;
        packet[44] = 8'h33;
        packet[45] = 8'h44;
        packet[46] = 8'h55;

        for (i = 0; i < 47; i = i + 1)
            send_byte(packet[i]);

        finish_packet();

        wait(packet_valid);

        #1;

        if (command !== 8'h01)
            $fatal(1, "Command mismatch");

        if (ad_length !== 16'd3)
            $fatal(1, "AD length mismatch");

        if (plaintext_length !== 16'd5)
            $fatal(1, "Plaintext length mismatch");

        if (key !== 128'h000102030405060708090A0B0C0D0E0F)
            $fatal(1, "Key mismatch");

        if (nonce !== 128'h101112131415161718191A1B1C1D1E1F)
            $fatal(1, "Nonce mismatch");

        if (ad_buffer[23:0] !== 24'hCCBBAA)
            $fatal(1, "AD byte order mismatch");

        if (plaintext_buffer[39:0] !== 40'h5544332211)
            $fatal(1, "Plaintext byte order mismatch");

        if (packet_error)
            $fatal(1, "Unexpected packet error");

        $display("COMMAND PARSER TEST PASSED");
        $display("Command: %h", command);
        $display("AD length: %0d", ad_length);
        $display("Plaintext length: %0d", plaintext_length);
        $display("Key: %h", key);
        $display("Nonce: %h", nonce);

        $finish;

    end

    initial begin
        #100000;
        $fatal(1, "Testbench timeout");
    end

endmodule
