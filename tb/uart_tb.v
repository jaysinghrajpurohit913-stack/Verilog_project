`timescale 1ns/1ps
// Self-checking testbench: TX -> RX loopback, framing error and glitch tests
module uart_tb;
    localparam CPB = 16;
    reg clk = 0, rst = 1, start = 0, inject = 0, inject_val = 1;
    reg [7:0] din = 0;
    wire tx, busy, valid, frame_err;
    wire [7:0] dout;
    wire line = inject ? inject_val : tx;
    integer errors = 0, got = 0, ferr = 0, i;

    always #10 clk = ~clk;

    uart_tx #(.CLKS_PER_BIT(CPB)) u_tx (.clk(clk), .rst(rst), .start(start),
        .data(din), .tx(tx), .busy(busy));
    uart_rx #(.CLKS_PER_BIT(CPB)) u_rx (.clk(clk), .rst(rst), .rx(line),
        .data(dout), .valid(valid), .frame_err(frame_err));

    always @(posedge clk) begin
        if (valid) got = got + 1;
        if (frame_err) ferr = ferr + 1;
    end

    task verify(input ok, input [8*24-1:0] name);
        if (!ok) begin errors = errors + 1; $display("FAIL: %0s", name); end
    endtask

    task send(input [7:0] b);
        integer prev;
        begin
            prev = got;
            @(negedge clk); din = b; start = 1;
            @(negedge clk); start = 0;
            wait (!busy);
            repeat (CPB) @(negedge clk);
            verify(got == prev + 1 && dout == b, "loopback byte");
        end
    endtask

    initial begin
        $dumpfile("uart.vcd"); $dumpvars(0, uart_tb);
        repeat (4) @(negedge clk); rst = 0;

        send(8'h00); send(8'hFF); send(8'h55); send(8'hA5);
        for (i = 0; i < 50; i = i + 1) send($random);

        // framing error: line held low through the stop bit
        @(negedge clk); inject = 1; inject_val = 0;
        repeat (CPB*10) @(negedge clk);
        inject_val = 1;
        repeat (CPB*12) @(negedge clk);
        verify(ferr == 1, "framing error");

        // short glitch must be ignored
        i = got;
        inject_val = 0; repeat (3) @(negedge clk); inject_val = 1;
        repeat (CPB*12) @(negedge clk);
        verify(got == i && ferr == 1, "glitch rejection");
        inject = 0;

        send(8'h3C);
        if (errors == 0) $display("ALL TESTS PASSED (%0d bytes)", got);
        else $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule
