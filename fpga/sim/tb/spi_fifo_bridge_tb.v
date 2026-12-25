`timescale 1ns / 1ps

module spi_fifo_bridge_tb;

    reg reset;
    reg sclk;
    reg cs_n;
    reg mosi;
    reg [7:0] tx_data;
    reg sys_clk;
    reg fifo_rd_en;

    wire miso;
    wire [7:0] fifo_rd_data;
    wire fifo_empty;
    wire fifo_full;
    wire overflow;

    integer i;

    spi_fifo_bridge uut (
        .reset(reset),
        .sclk(sclk),
        .cs_n(cs_n),
        .mosi(mosi),
        .miso(miso),
        .tx_data(tx_data),
        .sys_clk(sys_clk),
        .fifo_rd_en(fifo_rd_en),
        .fifo_rd_data(fifo_rd_data),
        .fifo_empty(fifo_empty),
        .fifo_full(fifo_full),
        .overflow(overflow)
    );

    always #10 sys_clk = ~sys_clk;

    task send_byte;
        input [7:0] data;
        begin
            for (i = 7; i >= 0; i = i - 1) begin
                mosi = data[i];
                #5;
                sclk = 1;
                #5;
                sclk = 0;
                #5;
            end
        end
    endtask

    task read_byte;
        input [7:0] expected;
        begin
            while (fifo_empty)
                @(posedge sys_clk);

            #1;

            if (fifo_rd_data !== expected)
                $display("READ FAILED: Expected %02h, Got %02h", expected, fifo_rd_data);
            else
                $display("READ PASSED: %02h", fifo_rd_data);

            @(negedge sys_clk);
            fifo_rd_en = 1;
            @(negedge sys_clk);
            fifo_rd_en = 0;
        end
    endtask

    initial begin
        reset = 1;
        sclk = 0;
        cs_n = 1;
        mosi = 0;
        tx_data = 0;
        sys_clk = 0;
        fifo_rd_en = 0;

        #30;
        reset = 0;

        #20;
        cs_n = 0;

        send_byte(8'hA5);
        send_byte(8'h3C);
        send_byte(8'h69);
        send_byte(8'hF0);

        #5;
        cs_n = 1;

        #100;
        $display("Final FIFO write pointer: %0d", uut.fifo.wr_bin);
        $display("Write pointer: %0d", uut.fifo.wr_bin);
        $display("Read pointer: %0d", uut.fifo.rd_bin);
        $display("FIFO empty: %b", fifo_empty);
        $display("FIFO full: %b", fifo_full);
        $display("Overflow: %b", overflow);

        read_byte(8'hA5);
        read_byte(8'h3C);
        read_byte(8'h69);
        read_byte(8'hF0);

        #30;

        if (fifo_empty && !overflow)
            $display("SPI FIFO BRIDGE TEST PASSED");
        else
            $display("SPI FIFO BRIDGE TEST FAILED");

        $finish;
    end
    
    always @(posedge sclk) begin
    if (!cs_n)
        $display("SPI rising edge: time=%0t bit_count=%0d rx_valid=%b rx_data=%02h",
                 $time, uut.spi.bit_count, uut.spi_rx_valid, uut.spi_rx_data);
end

always @(negedge sclk) begin
    if (!cs_n) begin
        $display("Before update: time=%0t valid=%b data=%02h wr_en=%b wr_bin=%0d",
                 $time, uut.spi_rx_valid, uut.spi_rx_data,
                 uut.fifo.wr_en, uut.fifo.wr_bin);

        #1;

        $display("After update:  time=%0t wr_bin=%0d",
                 $time, uut.fifo.wr_bin);
    end
end


always @(posedge uut.fifo_wr_clk) begin
    $display("FIFO write clock: time=%0t reset=%b wr_en=%b full=%b wr_bin=%0d wr_bin_next=%0d",
             $time,
             reset,
             uut.fifo.wr_en,
             uut.fifo.full,
             uut.fifo.wr_bin,
             uut.fifo.wr_bin_next);
end

endmodule
