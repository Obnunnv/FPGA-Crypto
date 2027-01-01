
`timescale 1ns / 1ps

module spi_slave_tb;

    reg reset;
    reg sclk;
    reg cs_n;
    reg mosi;
    reg [7:0] tx_data;

    wire miso;
    wire [7:0] rx_data;
    wire rx_valid;

    reg [7:0] tx_received_1;
    reg [7:0] tx_received_2;
    reg [7:0] rx_received_1;
    reg [7:0] rx_received_2;

    integer i;

    spi_slave uut (
        .reset(reset),
        .sclk(sclk),
        .cs_n(cs_n),
        .mosi(mosi),
        .miso(miso),
        .tx_data(tx_data),
        .rx_data(rx_data),
        .rx_valid(rx_valid)
    );

    initial begin
        reset = 1;
        sclk = 0;
        cs_n = 1;
        mosi = 0;
        tx_data = 8'hA5;

        #20;
        reset = 0;
        #1;
        cs_n = 0;
        #5;

        for (i = 7; i >= 0; i = i - 1) begin
            mosi = (8'h3C >> i) & 1;
            tx_received_1[i] = miso;

            #5;
            sclk = 1;
            #1;

            if (i == 0) begin
                rx_received_1 = rx_data;
                tx_data = 8'h69;
            end

            #4;
            sclk = 0;
            #5;
        end

        for (i = 7; i >= 0; i = i - 1) begin
            mosi = (8'hF0 >> i) & 1;
            tx_received_2[i] = miso;

            #5;
            sclk = 1;
            #1;

            if (i == 0)
                rx_received_2 = rx_data;

            #4;
            sclk = 0;
            #5;
        end

        cs_n = 1;

        $display("First received:  %02h", rx_received_1);
        $display("Second received: %02h", rx_received_2);
        $display("First transmitted:  %02h", tx_received_1);
        $display("Second transmitted: %02h", tx_received_2);

        if (rx_received_1 == 8'h3C &&
            rx_received_2 == 8'hF0 &&
            tx_received_1 == 8'hA5 &&
            tx_received_2 == 8'h69)
            $display("MULTI-BYTE SPI TEST PASSED");
        else
            $display("MULTI-BYTE SPI TEST FAILED");

        #20;
        $finish;
    end

endmodule
