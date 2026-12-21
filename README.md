# UART Transmitter and Receiver (Verilog)

8N1 UART with a parameterised baud divider (`CLKS_PER_BIT` = clock / baud).

- `rtl/uart_tx.v`: 4-state FSM (IDLE, START, DATA, STOP), LSB first
- `rtl/uart_rx.v`: 2-FF input synchroniser, mid-bit sampling, glitch rejection, framing-error flag
- `tb/uart_tb.v`: self-checking testbench (loopback of fixed and random bytes, framing error, glitch)

## Run (Icarus Verilog)

    iverilog -g2012 -o uart_sim rtl/uart_tx.v rtl/uart_rx.v tb/uart_tb.v
    vvp uart_sim

Waveform: open `uart.vcd` in GTKWave.

Status: verified in simulation only; not yet tested on FPGA hardware.
"# Verilog_project" 
