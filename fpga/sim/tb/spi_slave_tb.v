`timescale 1ns / 1ps

module spi_slave_tb;

    reg sclk;
    reg cs_n;
    reg mosi;
    reg [7:0] tx_data;

    wire miso;
    wire [7:0] rx_data;
    wire rx_valid;

    reg [7:0] tx_received;
    integer i;

    spi_slave uut (
        .sclk(sclk),
        .cs_n(cs_n),
        .mosi(mosi),
        .miso(miso),
        .tx_data(tx_data),
        .rx_data(rx_data),
        .rx_valid(rx_valid)
    );

    initial begin
        sclk = 0;
        cs_n = 1;
        mosi = 0;
        tx_data = 8'hA5;
        tx_received = 0;

        #20;
        cs_n = 0;
        #10;

        for (i = 7; i >= 0; i = i - 1) begin
            mosi = (8'h3C >> i) & 1;
            tx_received[i] = miso;

            #5;
            sclk = 1;
            #5;
            sclk = 0;
            #5;
        end

        #5;

        $display("Received MOSI: %02h", rx_data);
        $display("Transmitted MISO: %02h", tx_received);
        $display("RX Valid: %b", rx_valid);

        if (rx_data == 8'h3C && tx_received == 8'hA5 && rx_valid)
            $display("SPI TEST PASSED");
        else
            $display("SPI TEST FAILED");

        #20;
        $finish;
    end

endmodule
