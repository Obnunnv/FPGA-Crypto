
`timescale 1ns / 1ps

module spi_slave(
    input wire reset,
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

    // In Mode 0 the master samples on rising edges. Present bit 7 directly
    // while a byte is idle, then advance the remaining bits after each sample.
    assign miso = cs_n ? 1'b0 :
                  (bit_count == 3'd0 ? tx_data[7] : tx_shift[7]);

    always @(posedge sclk or posedge cs_n or posedge reset) begin
        if (reset || cs_n) begin
            rx_shift <= 0;
            rx_data <= 0;
            bit_count <= 0;
            rx_valid <= 0;
        end else begin
            rx_valid <= 0;
            rx_shift <= {rx_shift[6:0], mosi};

            if (bit_count == 3'd7) begin
                rx_data <= {rx_shift[6:0], mosi};
                rx_valid <= 1;
                bit_count <= 0;
            end else begin
                bit_count <= bit_count + 1'b1;
            end
        end
    end

    always @(negedge sclk or posedge cs_n or posedge reset) begin
        if (reset || cs_n) begin
            tx_shift <= 0;
            tx_byte_index <= 0;
        end else if (bit_count == 3'd0) begin
            // The eighth rising edge completed the prior byte. Advance the
            // transmit index on its falling edge so the next MSB is ready.
            tx_byte_index <= tx_byte_index + 1'b1;
        end else if (bit_count == 3'd1) begin
            // First falling edge after a byte's first sampled bit.
            tx_shift <= {tx_data[6:0], 1'b0};
        end else begin
            tx_shift <= {tx_shift[6:0], 1'b0};
        end
    end

endmodule
