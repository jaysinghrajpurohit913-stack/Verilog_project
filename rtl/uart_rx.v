`timescale 1ns/1ps
// UART receiver (8N1): 2-flip-flop synchroniser and mid-bit sampling
module uart_rx #(parameter CLKS_PER_BIT = 434) (
    input  wire       clk,
    input  wire       rst,
    input  wire       rx,
    output reg  [7:0] data,
    output reg        valid,      // 1-cycle pulse: good byte
    output reg        frame_err   // 1-cycle pulse: stop bit was low
);
    localparam IDLE = 2'd0, START = 2'd1, DATA = 2'd2, STOP = 2'd3;
    reg [1:0]  state;
    reg [31:0] cnt;
    reg [2:0]  bit_idx;
    reg [7:0]  shift;
    reg        rx_meta, rx_sync;

    always @(posedge clk) begin
        if (rst) begin rx_meta <= 1'b1; rx_sync <= 1'b1; end
        else     begin rx_meta <= rx;   rx_sync <= rx_meta; end
    end

    always @(posedge clk) begin
        if (rst) begin
            state <= IDLE; cnt <= 0; bit_idx <= 0; shift <= 0;
            data <= 0; valid <= 0; frame_err <= 0;
        end else begin
            valid <= 0; frame_err <= 0;
            cnt <= cnt + 1;
            case (state)
                IDLE: begin
                    cnt <= 0;
                    if (!rx_sync) state <= START;
                end
                START: if (cnt == CLKS_PER_BIT/2 - 1) begin   // middle of start bit
                    cnt <= 0; bit_idx <= 0;
                    state <= rx_sync ? IDLE : DATA;           // reject glitches
                end
                DATA: if (cnt == CLKS_PER_BIT - 1) begin
                    cnt <= 0;
                    shift <= {rx_sync, shift[7:1]};           // LSB first
                    if (bit_idx == 3'd7) state <= STOP;
                    bit_idx <= bit_idx + 3'd1;
                end
                STOP: if (cnt == CLKS_PER_BIT - 1) begin
                    cnt <= 0; state <= IDLE;
                    if (rx_sync) begin data <= shift; valid <= 1'b1; end
                    else frame_err <= 1'b1;
                end
            endcase
        end
    end
endmodule
