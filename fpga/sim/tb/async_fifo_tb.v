`timescale 1ns / 1ps

module async_fifo_tb;

    reg reset;

    reg wr_clk;
    reg wr_en;
    reg [7:0] wr_data;
    wire full;

    reg rd_clk;
    reg rd_en;
    wire [7:0] rd_data;
    wire empty;

    integer i;

    async_fifo uut (
        .reset(reset),
        .wr_clk(wr_clk),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .rd_clk(rd_clk),
        .rd_en(rd_en),
        .rd_data(rd_data),
        .empty(empty)
    );

    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;

    task write_byte;
        input [7:0] data;
        begin
            @(negedge wr_clk);
            wr_data = data;
            wr_en = 1;
            @(negedge wr_clk);
            wr_en = 0;
        end
    endtask

    task read_byte;
        input [7:0] expected;
        begin
            @(negedge rd_clk);

            while (empty)
                @(negedge rd_clk);

            if (rd_data !== expected)
                $display("READ FAILED: Expected %02h, Got %02h", expected, rd_data);
            else
                $display("READ PASSED: %02h", rd_data);

            rd_en = 1;
            @(negedge rd_clk);
            rd_en = 0;
        end
    endtask

    initial begin
        reset = 1;
        wr_clk = 0;
        rd_clk = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;

        #30;
        reset = 0;

        write_byte(8'hA5);
        write_byte(8'h3C);
        write_byte(8'h69);
        write_byte(8'hF0);

        #40;

        read_byte(8'hA5);
        read_byte(8'h3C);
        read_byte(8'h69);
        read_byte(8'hF0);

        #30;

        if (empty)
            $display("ASYNC FIFO TEST PASSED");
        else
            $display("ASYNC FIFO TEST FAILED");

        $finish;
    end

endmodule
