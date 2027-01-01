
`timescale 1ns / 1ps

module ascon_spi_top_tb;

    reg sys_clk = 0;
    reg reset = 1;

    reg sclk = 0;
    reg cs_n = 1;
    reg mosi = 0;

    wire miso;

    wire [127:0] ciphertext_block;
    wire ciphertext_valid;
    wire [4:0] ciphertext_length;
    wire [127:0] tag;

    wire busy;
    wire done;
    wire packet_error;
    wire response_available;
    wire fifo_full;
    wire overflow;

    reg [127:0] captured_block0 = 0;
    reg [127:0] captured_block1 = 0;

    reg [4:0] captured_length0 = 0;
    reg [4:0] captured_length1 = 0;

    reg done_seen = 0;

    reg [7:0] response [0:38];
    reg [7:0] received_byte;

    integer block_count = 0;
    integer timeout_count = 0;
    integer i;

    ascon_spi_top dut (
        .sys_clk(sys_clk),
        .reset(reset),
        .sclk(sclk),
        .cs_n(cs_n),
        .mosi(mosi),
        .miso(miso),
        .ciphertext_block(ciphertext_block),
        .ciphertext_valid(ciphertext_valid),
        .ciphertext_length(ciphertext_length),
        .tag(tag),
        .busy(busy),
        .done(done),
        .packet_error(packet_error),
        .response_available(response_available),
        .fifo_full(fifo_full),
        .overflow(overflow)
    );

    always #5 sys_clk = ~sys_clk;

    always @(posedge sys_clk) begin
        if (done)
            done_seen <= 1;

        if (ciphertext_valid) begin
            if (block_count == 0) begin
                captured_block0 <= ciphertext_block;
                captured_length0 <= ciphertext_length;
            end else if (block_count == 1) begin
                captured_block1 <= ciphertext_block;
                captured_length1 <= ciphertext_length;
            end

            block_count <= block_count + 1;
        end
    end

    task send_byte;
        input [7:0] data;
        integer bit_index;
        begin
            for (bit_index = 7; bit_index >= 0; bit_index = bit_index - 1) begin
                mosi = data[bit_index];
                #50;
                sclk = 1;
                #50;
                sclk = 0;
                #50;
            end
        end
    endtask

    task transfer_byte;
        input [7:0] data;
        output [7:0] received;
        integer bit_index;
        begin
            received = 0;

            for (bit_index = 7; bit_index >= 0; bit_index = bit_index - 1) begin
                mosi = data[bit_index];
                #50;
                received[bit_index] = miso;
                sclk = 1;
                #50;
                sclk = 0;
                #50;
            end
        end
    endtask

    initial begin

        #100;
        reset = 0;
        #100;

        cs_n = 0;
        #100;

        send_byte(8'hA5);
        send_byte(8'h5A);
        send_byte(8'h01);

        send_byte(8'h00);
        send_byte(8'h03);

        send_byte(8'h00);
        send_byte(8'h12);

        for (i = 0; i < 16; i = i + 1)
            send_byte(i[7:0]);

        for (i = 0; i < 16; i = i + 1)
            send_byte(i + 8'h10);

        send_byte(8'h30);
        send_byte(8'h31);
        send_byte(8'h32);

        for (i = 0; i < 18; i = i + 1)
            send_byte(i + 8'h20);

        cs_n = 1;
        mosi = 0;
        repeat (4) @(posedge sys_clk);

        $display("SPI PACKET TRANSMISSION COMPLETED");

        while (!done_seen && timeout_count < 50000) begin
            @(posedge sys_clk);
            timeout_count = timeout_count + 1;
        end

        #100;

        if (!done_seen)
            $fatal(1, "TIMEOUT: PACKET ENGINE DID NOT COMPLETE");

        if (packet_error)
            $fatal(1, "PACKET ERROR");

        if (overflow)
            $fatal(1, "FIFO OVERFLOW");

        if (block_count != 2)
            $fatal(1, "INCORRECT CIPHERTEXT BLOCK COUNT: %0d", block_count);

        if (captured_block0 !== 128'hC4941DCDDAD40A1CDCC601F42BD5D066)
            $fatal(1, "FIRST CIPHERTEXT BLOCK MISMATCH: %h", captured_block0);

        if (captured_block1 !== 128'h0000000000000000000000000000F1F3)
            $fatal(1, "SECOND CIPHERTEXT BLOCK MISMATCH: %h", captured_block1);

        if (captured_length0 != 16)
            $fatal(1, "FIRST CIPHERTEXT LENGTH INCORRECT");

        if (captured_length1 != 2)
            $fatal(1, "SECOND CIPHERTEXT LENGTH INCORRECT");

        if (tag !== 128'h7915AB4188784520AACC107FF4A82EC5)
            $fatal(1, "AUTHENTICATION TAG MISMATCH: %h", tag);

        if (!response_available)
            $fatal(1, "RESPONSE READY DID NOT ASSERT");

        $display("ENCRYPTION VERIFIED");
        $display("Starting SPI response readback");

        #200;

        cs_n = 0;
        #100;

        for (i = 0; i < 39; i = i + 1) begin
            transfer_byte(8'h00, received_byte);
            response[i] = received_byte;
        end

        cs_n = 1;
        mosi = 0;

        if (response[0] !== 8'h5A)
            $fatal(1, "RESPONSE START MARKER BYTE 0 INCORRECT: %h", response[0]);

        if (response[1] !== 8'hA5)
            $fatal(1, "RESPONSE START MARKER BYTE 1 INCORRECT: %h", response[1]);

        if (response[2] !== 8'h00)
            $fatal(1, "RESPONSE STATUS INCORRECT: %h", response[2]);

        if (response[3] !== 8'h00 || response[4] !== 8'h12)
            $fatal(1, "RESPONSE CIPHERTEXT LENGTH INCORRECT");

        for (i = 0; i < 18; i = i + 1) begin
            if (response[5+i] !==
                ((i < 16) ? captured_block0[i*8 +: 8] :
                            captured_block1[(i-16)*8 +: 8]))
                $fatal(1, "CIPHERTEXT RESPONSE BYTE %0d INCORRECT: %h",
                    i, response[5+i]);
        end

        if (response[23] !== 8'h79 ||
            response[24] !== 8'h15 ||
            response[25] !== 8'hAB ||
            response[26] !== 8'h41 ||
            response[27] !== 8'h88 ||
            response[28] !== 8'h78 ||
            response[29] !== 8'h45 ||
            response[30] !== 8'h20 ||
            response[31] !== 8'hAA ||
            response[32] !== 8'hCC ||
            response[33] !== 8'h10 ||
            response[34] !== 8'h7F ||
            response[35] !== 8'hF4 ||
            response[36] !== 8'hA8 ||
            response[37] !== 8'h2E ||
            response[38] !== 8'hC5)
            $fatal(1, "AUTHENTICATION TAG READBACK INCORRECT");

        if (response_available)
            $fatal(1, "RESPONSE READY DID NOT CLEAR AFTER READBACK");

        // An unsupported command must produce a readable status response.
        #100;
        cs_n = 0;
        #100;
        send_byte(8'hA5);
        send_byte(8'h5A);
        send_byte(8'h02);
        cs_n = 1;
        repeat (8) @(posedge sys_clk);

        if (!response_available)
            $fatal(1, "ERROR RESPONSE READY DID NOT ASSERT");

        cs_n = 0;
        #100;
        for (i = 0; i < 21; i = i + 1) begin
            transfer_byte(8'h00, received_byte);
            response[i] = received_byte;
        end
        cs_n = 1;
        repeat (4) @(posedge sys_clk);

        if (response[0] !== 8'h5A || response[1] !== 8'hA5 ||
            response[2] !== 8'h01 || response[3] !== 8'h00 ||
            response[4] !== 8'h00)
            $fatal(1, "ERROR RESPONSE HEADER/STATUS INCORRECT");
        for (i = 5; i < 21; i = i + 1)
            if (response[i] !== 8'h00)
                $fatal(1, "ERROR RESPONSE TAG NOT ZEROED");
        if (response_available)
            $fatal(1, "ERROR RESPONSE READY DID NOT CLEAR AFTER READBACK");

        $display("");
        $display("SPI FULL ROUND-TRIP TEST PASSED");
        $display("Ciphertext length: 18");
        $display("Authentication tag: %h", tag);
        $display("Response bytes: 39");
        $display("FIFO overflow: %b", overflow);
        $display("");

        $finish;

    end

endmodule
