`timescale 1ns/1ps
// UART transmitter: 8 data bits, no parity, 1 stop bit (8N1)
module uart_tx #(parameter CLKS_PER_BIT = 434) (   // 50 MHz / 115200 baud
    input  wire       clk,
    input  wire       rst,      // synchronous, active high
    input  wire       start,    // pulse while busy = 0
    input  wire [7:0] data,
    output reg        tx,
    output wire       busy
);
    localparam IDLE = 2'd0, START = 2'd1, DATA = 2'd2, STOP = 2'd3;
    reg [1:0]  state;
    reg [31:0] cnt;
    reg [2:0]  bit_idx;
    reg [7:0]  shift;

    assign busy = (state != IDLE);
    wire bit_done = (cnt == CLKS_PER_BIT - 1);

    always @(posedge clk) begin
        if (rst) begin
            state <= IDLE; tx <= 1'b1; cnt <= 0; bit_idx <= 0; shift <= 0;
        end else begin
            cnt <= (state == IDLE || bit_done) ? 0 : cnt + 1;
            case (state)
                IDLE: if (start) begin
                    shift <= data; tx <= 1'b0; state <= START;
                end
                START: if (bit_done) begin
                    tx <= shift[0]; bit_idx <= 0; state <= DATA;
                end
                DATA: if (bit_done) begin
                    if (bit_idx == 3'd7) begin
                        tx <= 1'b1; state <= STOP;
                    end else begin
                        tx <= shift[bit_idx + 3'd1]; bit_idx <= bit_idx + 3'd1;
                    end
                end
                STOP: if (bit_done) state <= IDLE;
            endcase
        end
    end
endmodule
