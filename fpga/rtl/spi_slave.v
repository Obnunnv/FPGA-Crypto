
`timescale 1ns / 1ps

module spi_slave(
    input wire sclk,
    input wire cs_n,
    input wire mosi,
    output wire miso,
    input wire [7:0] tx_data,
    output reg [7:0] rx_data,
    output reg rx_valid,
    output reg [15:0] tx_byte_index
);

    reg [7:0] rx_shift;
    reg [7:0] tx_shift;
    reg [2:0] bit_count;

    assign miso = cs_n ? 1'b0 : tx_shift[7];

    always @(posedge sclk or posedge cs_n) begin
        if (cs_n) begin
            rx_shift <= 0;
            rx_data <= 0;
            bit_count <= 0;
            rx_valid <= 0;
            tx_byte_index <= 0;
        end else begin
            rx_valid <= 0;
            rx_shift <= {rx_shift[6:0], mosi};

            if (bit_count == 3'd7) begin
                rx_data <= {rx_shift[6:0], mosi};
                rx_valid <= 1;
                bit_count <= 0;
                tx_byte_index <= tx_byte_index + 1'b1;
            end else begin
                bit_count <= bit_count + 1'b1;
            end
        end
    end

    always @(negedge sclk or negedge cs_n) begin
        if (!cs_n) begin
            if (bit_count == 0)
                tx_shift <= tx_data;
            else
                tx_shift <= {tx_shift[6:0], 1'b0};
        end
    end

endmodule
