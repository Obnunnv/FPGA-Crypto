
`timescale 1ns / 1ps

module ascon_spi_top #(
    parameter MAX_DATA_BYTES = 256
)(
    input wire sys_clk,
    input wire reset,

    input wire sclk,
    input wire cs_n,
    input wire mosi,
    output wire miso,

    output wire [127:0] ciphertext_block,
    output wire ciphertext_valid,
    output wire [4:0] ciphertext_length,

    output wire [127:0] tag,

    output wire busy,
    output wire done,
    output wire packet_error,
    output wire response_available,

    output wire fifo_full,
    output wire overflow
);

    wire [7:0] fifo_rd_data;
    wire fifo_empty;
    wire fifo_rd_en;

    wire [15:0] tx_byte_index;

    reg [7:0] response_mem [0:MAX_DATA_BYTES-1];
    reg [15:0] ciphertext_count;
    reg [15:0] response_length;
    reg [127:0] response_tag;
    reg [7:0] response_status;
    reg response_ready;

    reg [1:0] cs_sync;
    reg cs_sync_d;

    wire [7:0] tx_data;
    reg [7:0] tx_data_reg;

    integer i;

    assign tx_data = tx_data_reg;
    assign response_available = response_ready;

    always @(*) begin
        tx_data_reg = 0;

        if (response_ready) begin
            if (tx_byte_index == 0)
                tx_data_reg = 8'h5A;
            else if (tx_byte_index == 1)
                tx_data_reg = 8'hA5;
            else if (tx_byte_index == 2)
                tx_data_reg = response_status;
            else if (tx_byte_index == 3)
                tx_data_reg = response_length[15:8];
            else if (tx_byte_index == 4)
                tx_data_reg = response_length[7:0];
            else if (tx_byte_index < 5 + response_length)
                tx_data_reg = response_mem[tx_byte_index - 5];
            else if (tx_byte_index < 21 + response_length)
                tx_data_reg =
                    response_tag[127 - ((tx_byte_index - 5 - response_length) * 8) -: 8];
        end
    end

    always @(posedge sys_clk) begin
        if (reset) begin
            ciphertext_count <= 0;
            response_length <= 0;
            response_tag <= 0;
            response_status <= 0;
            response_ready <= 0;
            cs_sync <= 2'b11;
            cs_sync_d <= 1'b1;
        end else begin
            cs_sync <= {cs_sync[0], cs_n};
            cs_sync_d <= cs_sync[1];

            if (cs_sync[1] && !cs_sync_d && response_ready) begin
                response_ready <= 0;
                ciphertext_count <= 0;
                response_length <= 0;
                response_tag <= 0;
                response_status <= 0;
            end

            if (ciphertext_valid) begin
                for (i = 0; i < 16; i = i + 1) begin
                    if ((i < ciphertext_length) &&
                        (ciphertext_count + i < MAX_DATA_BYTES))
                        response_mem[ciphertext_count + i] <=
                            ciphertext_block[i*8 +: 8];
                end

                ciphertext_count <= ciphertext_count + ciphertext_length;
            end

            if (done) begin
                response_length <= ciphertext_count;
                response_tag <= tag;
                response_status <= 0;
                response_ready <= 1;
            end else if (packet_error) begin
                response_length <= 0;
                response_tag <= 0;
                response_status <= 8'h01;
                response_ready <= 1;
            end
        end
    end

    spi_fifo_bridge spi_bridge (
        .reset(reset),
        .sclk(sclk),
        .cs_n(cs_n),
        .mosi(mosi),
        .miso(miso),
        .tx_data(tx_data),
        .capture_enable(!response_ready),
        .tx_byte_index(tx_byte_index),
        .sys_clk(sys_clk),
        .fifo_rd_en(fifo_rd_en),
        .fifo_rd_data(fifo_rd_data),
        .fifo_empty(fifo_empty),
        .fifo_full(fifo_full),
        .overflow(overflow)
    );

    ascon_packet_engine #(
        .MAX_DATA_BYTES(MAX_DATA_BYTES)
    ) packet_engine (
        .clk(sys_clk),
        .reset(reset),
        .fifo_empty(fifo_empty),
        .fifo_data(fifo_rd_data),
        .fifo_rd_en(fifo_rd_en),
        .ciphertext_block(ciphertext_block),
        .ciphertext_valid(ciphertext_valid),
        .ciphertext_length(ciphertext_length),
        .tag(tag),
        .busy(busy),
        .done(done),
        .packet_error(packet_error)
    );

endmodule
