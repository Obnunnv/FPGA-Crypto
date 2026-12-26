initial begin

    repeat (3) @(negedge clk);
    reset = 0;

    send_byte(8'hA5);
    send_byte(8'h5A);
    send_byte(8'h01);

    send_byte(8'h00);
    send_byte(8'h00);

    send_byte(8'h00);
    send_byte(8'h00);

    for (i = 0; i < 16; i = i + 1)
        send_byte(i);

    for (i = 0; i < 16; i = i + 1)
        send_byte(i + 8'h10);

    @(negedge clk);
    fifo_empty = 1;

    wait (busy == 1);
    wait (done == 1);

    captured_tag = tag;

    if (packet_error)
        $fatal(1, "Packet parser reported an error");

    if (ciphertext_count != 0)
        $fatal(1, "Unexpected ciphertext output");

    if (captured_tag !== 128'h4F9C278211BEC9316BF68F46EE8B2EC6)
        $fatal(1, "NIST KAT 1 TAG MISMATCH: %h", captured_tag);

    $display("NIST KAT 1 PASSED");
    $display("Authentication tag: %h", captured_tag);

    $finish;
end
