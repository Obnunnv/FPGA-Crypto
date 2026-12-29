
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

    wire fifo_full;
    wire overflow;

    reg [7:0] tx_data = 0;

    reg [127:0] captured_block0;
    reg [127:0] captured_block1;

    reg [4:0] captured_length0;
    reg [4:0] captured_length1;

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

        .tx_data(tx_data),

        .ciphertext_block(ciphertext_block),
        .ciphertext_valid(ciphertext_valid),
        .ciphertext_length(ciphertext_length),

        .tag(tag),

        .busy(busy),
        .done(done),
        .packet_error(packet_error),

        .fifo_full(fifo_full),
        .overflow(overflow)
    );

    always #5 sys_clk = ~sys_clk;

    always @(posedge sys_clk) begin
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

    initial begin

        captured_block0 = 0;
        captured_block1 = 0;
        captured_length0 = 0;
        captured_length1 = 0;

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

        $display("SPI PACKET TRANSMISSION COMPLETED");

        while (!done && timeout_count < 50000) begin
            @(posedge sys_clk);
            timeout_count = timeout_count + 1;
        end

        #20;

        if (!done)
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

        $display("");
        $display("SPI INTEGRATION TEST PASSED");
        $display("Ciphertext block 0: %h", captured_block0);
        $display("Ciphertext block 1: %h", captured_block1);
        $display("Authentication tag: %h", tag);
        $display("FIFO overflow: %b", overflow);
        $display("");

        $finish;

    end

endmodule
