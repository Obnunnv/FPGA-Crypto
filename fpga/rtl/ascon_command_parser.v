`timescale 1ns / 1ps

module ascon_command_parser #(
    parameter MAX_DATA_BYTES = 256
)(
    input wire clk,
    input wire reset,

    input wire fifo_empty,
    input wire [7:0] fifo_data,
    output wire fifo_rd_en,

    output reg [7:0] command,
    output reg [15:0] ad_length,
    output reg [15:0] plaintext_length,

    output reg [127:0] key,
    output reg [127:0] nonce,

    output reg [MAX_DATA_BYTES*8-1:0] ad_buffer,
    output reg [MAX_DATA_BYTES*8-1:0] plaintext_buffer,

    output reg packet_valid,
    output reg packet_error
);

    localparam WAIT_A5 = 4'd0;
    localparam WAIT_5A = 4'd1;
    localparam READ_COMMAND = 4'd2;
    localparam READ_AD_HIGH = 4'd3;
    localparam READ_AD_LOW = 4'd4;
    localparam READ_PT_HIGH = 4'd5;
    localparam READ_PT_LOW = 4'd6;
    localparam READ_KEY = 4'd7;
    localparam READ_NONCE = 4'd8;
    localparam READ_AD = 4'd9;
    localparam READ_PT = 4'd10;
    localparam COMPLETE = 4'd11;
    localparam ERROR = 4'd12;

    reg [3:0] state;

    reg [7:0] ad_high;
    reg [15:0] byte_count;

    wire fifo_read;

    assign fifo_read = !fifo_empty &&
        (state == WAIT_A5 ||
         state == WAIT_5A ||
         state == READ_COMMAND ||
         state == READ_AD_HIGH ||
         state == READ_AD_LOW ||
         state == READ_PT_HIGH ||
         state == READ_PT_LOW ||
         state == READ_KEY ||
         state == READ_NONCE ||
         state == READ_AD ||
         state == READ_PT);

    assign fifo_rd_en = fifo_read;

    always @(posedge clk) begin
        if (reset) begin
            state <= WAIT_A5;
            command <= 0;
            ad_length <= 0;
            plaintext_length <= 0;
            key <= 0;
            nonce <= 0;
            ad_high <= 0;
            byte_count <= 0;
            packet_valid <= 0;
            packet_error <= 0;
        end else begin

            packet_valid <= 0;
            packet_error <= 0;

            case (state)

                WAIT_A5: begin
                    if (fifo_read && fifo_data == 8'hA5)
                        state <= WAIT_5A;
                end

                WAIT_5A: begin
                    if (fifo_read) begin
                        if (fifo_data == 8'h5A)
                            state <= READ_COMMAND;
                        else if (fifo_data != 8'hA5)
                            state <= WAIT_A5;
                    end
                end

                READ_COMMAND: begin
                    if (fifo_read) begin
                        command <= fifo_data;

                        if (fifo_data == 8'h01)
                            state <= READ_AD_HIGH;
                        else
                            state <= ERROR;
                    end
                end

                READ_AD_HIGH: begin
                    if (fifo_read) begin
                        ad_high <= fifo_data;
                        state <= READ_AD_LOW;
                    end
                end

                READ_AD_LOW: begin
                    if (fifo_read) begin
                        ad_length <= {ad_high, fifo_data};

                        if ({ad_high, fifo_data} > MAX_DATA_BYTES)
                            state <= ERROR;
                        else
                            state <= READ_PT_HIGH;
                    end
                end

                READ_PT_HIGH: begin
                    if (fifo_read) begin
                        ad_high <= fifo_data;
                        state <= READ_PT_LOW;
                    end
                end

                READ_PT_LOW: begin
                    if (fifo_read) begin
                        plaintext_length <= {ad_high, fifo_data};

                        if ({ad_high, fifo_data} > MAX_DATA_BYTES)
                            state <= ERROR;
                        else begin
                            byte_count <= 0;
                            state <= READ_KEY;
                        end
                    end
                end

                READ_KEY: begin
                    if (fifo_read) begin
                        key[127-(byte_count*8) -: 8] <= fifo_data;

                        if (byte_count == 15) begin
                            byte_count <= 0;
                            state <= READ_NONCE;
                        end else begin
                            byte_count <= byte_count + 1'b1;
                        end
                    end
                end

                READ_NONCE: begin
                    if (fifo_read) begin
                        nonce[127-(byte_count*8) -: 8] <= fifo_data;

                        if (byte_count == 15) begin
                            byte_count <= 0;

                            if (ad_length != 0)
                                state <= READ_AD;
                            else if (plaintext_length != 0)
                                state <= READ_PT;
                            else
                                state <= COMPLETE;

                        end else begin
                            byte_count <= byte_count + 1'b1;
                        end
                    end
                end

                READ_AD: begin
                    if (fifo_read) begin
                        if (byte_count == ad_length - 1'b1) begin
                            byte_count <= 0;

                            if (plaintext_length != 0)
                                state <= READ_PT;
                            else
                                state <= COMPLETE;

                        end else begin
                            byte_count <= byte_count + 1'b1;
                        end
                    end
                end

                READ_PT: begin
                    if (fifo_read) begin
                        if (byte_count == plaintext_length - 1'b1) begin
                            byte_count <= 0;
                            state <= COMPLETE;
                        end else begin
                            byte_count <= byte_count + 1'b1;
                        end
                    end
                end

                COMPLETE: begin
                    packet_valid <= 1;
                    state <= WAIT_A5;
                end

                ERROR: begin
                    packet_error <= 1;
                    state <= WAIT_A5;
                end

                default: state <= WAIT_A5;

            endcase
        end
    end

    // Data buffers: one byte-wide write enable per position, no reset.
    integer j;

    always @(posedge clk) begin
        for (j = 0; j < MAX_DATA_BYTES; j = j + 1) begin
            if (fifo_read && byte_count == j) begin
                if (state == READ_AD)
                    ad_buffer[j*8 +: 8] <= fifo_data;
                if (state == READ_PT)
                    plaintext_buffer[j*8 +: 8] <= fifo_data;
            end
        end
    end

endmodule
