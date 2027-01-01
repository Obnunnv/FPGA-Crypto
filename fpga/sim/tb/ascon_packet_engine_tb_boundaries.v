`timescale 1ns / 1ps

module ascon_packet_engine_tb_boundaries;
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

    reg [255:0] captured_ciphertext = 0;
    integer captured_count = 0;
    integer byte_i;
    integer timeout_count;
    reg done_seen = 0;

    always #5 clk = ~clk;

    ascon_packet_engine dut (
        .clk(clk), .reset(reset),
        .fifo_empty(fifo_empty), .fifo_data(fifo_data), .fifo_rd_en(fifo_rd_en),
        .ciphertext_block(ciphertext_block), .ciphertext_valid(ciphertext_valid),
        .ciphertext_length(ciphertext_length), .tag(tag),
        .busy(busy), .done(done), .packet_error(packet_error)
    );

    always @(posedge clk) begin
        if (done) done_seen <= 1;
        if (ciphertext_valid) begin
            for (byte_i = 0; byte_i < ciphertext_length; byte_i = byte_i + 1) begin
                captured_ciphertext[captured_count*8 +: 8] =
                    ciphertext_block[byte_i*8 +: 8];
                captured_count = captured_count + 1;
            end
        end
    end

    task send_byte;
        input [7:0] value;
        begin
            @(negedge clk);
            fifo_data = value;
            fifo_empty = 0;
            @(posedge clk);
            #1;
        end
    endtask

    task run_case;
        input [15:0] ad_len;
        input [15:0] pt_len;
        input [7:0] ad_base;
        input [7:0] pt_base;
        input [135:0] expected_ciphertext;
        input [127:0] expected_tag;
        integer i;
        begin
            captured_ciphertext = 0;
            captured_count = 0;
            timeout_count = 0;
            done_seen = 0;

            send_byte(8'hA5); send_byte(8'h5A); send_byte(8'h01);
            send_byte(ad_len[15:8]); send_byte(ad_len[7:0]);
            send_byte(pt_len[15:8]); send_byte(pt_len[7:0]);
            for (i = 0; i < 16; i = i + 1) send_byte(i[7:0]);
            for (i = 0; i < 16; i = i + 1) send_byte(i + 8'h10);
            for (i = 0; i < ad_len; i = i + 1) send_byte(ad_base + i);
            for (i = 0; i < pt_len; i = i + 1) send_byte(pt_base + i);

            @(negedge clk);
            fifo_empty = 1;
            while (!done_seen && timeout_count < 10000) begin
                @(posedge clk);
                timeout_count = timeout_count + 1;
            end
            #1;

            if (!done_seen) $fatal(1, "BOUNDARY PACKET TIMED OUT");
            if (packet_error) $fatal(1, "BOUNDARY PACKET PARSE ERROR");
            if (captured_count != pt_len)
                $fatal(1, "CIPHERTEXT LENGTH MISMATCH: got %0d expected %0d",
                    captured_count, pt_len);
            for (i = 0; i < pt_len; i = i + 1) begin
                if (captured_ciphertext[i*8 +: 8] !== expected_ciphertext[i*8 +: 8])
                    $fatal(1, "CIPHERTEXT BYTE %0d MISMATCH", i);
            end
            if (tag !== expected_tag)
                $fatal(1, "BOUNDARY TAG MISMATCH: %032h", tag);
        end
    endtask

    initial begin
        repeat (3) @(negedge clk);
        reset = 0;

        run_case(16, 16, 8'h40, 8'h60,
            136'h008B7617D921F81F7289AE753BAEBC0AA5,
            128'h6ECE3F643D104E5FB282CA7D336A23C6);
        run_case(17, 17, 8'h50, 8'h70,
            136'h79AA744E7256D92C9E852D9A015B5619E2,
            128'hEF0E48CBA8BA960DCEB1395F93E7E585);

        $display("ASCON EXACT AND PARTIAL BLOCK BOUNDARIES PASSED");
        $finish;
    end
endmodule
