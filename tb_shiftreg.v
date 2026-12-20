`timescale 1ns/1ps

module tb_shiftreg;

    reg clk = 0;
    reg rst = 1;
    reg serial_in = 0;
    wire [3:0] q;

    reg [3:0] expected = 0;
    integer errors = 0;
    integer checks  = 0;

    shift_register dut (.clk(clk), .rst(rst), .serial_in(serial_in), .q(q));

    always #5 clk = ~clk;

    always @(posedge clk) begin
        #1;
        if (rst) expected = 4'b0000;
        else     expected = {expected[2:0], serial_in};

        checks = checks + 1;
        if (q !== expected) begin
            $display("MISMATCH at %0t: expected %b, got %b", $time, expected, q);
            errors = errors + 1;
        end
    end

    initial begin
        $dumpfile("shiftreg.vcd");
        $dumpvars(0, tb_shiftreg);

        #22 rst = 0;

        #10 serial_in = 1;
        #10 serial_in = 0;
        #10 serial_in = 0;
        #10 serial_in = 1;
        #10 serial_in = 1;
        #60 serial_in = 0;

        #50;
        if (errors == 0) $display("PASS - %0d checks, 0 errors", checks);
        else             $display("FAIL - %0d errors in %0d checks", errors, checks);
        $finish;
    end

endmodule
