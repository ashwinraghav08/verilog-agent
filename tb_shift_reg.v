`timescale 1ns/1ps
module tb;
  reg clk = 0, rst_n = 0, in = 0;
  wire [3:0] q;
  reg  [3:0] expected = 0;
  reg  [11:0] bits = 12'b1011_0011_1000;
  integer i, checks = 0, errors = 0;

  shift_reg dut (.clk(clk), .rst_n(rst_n), .in(in), .q(q));
  always #5 clk = ~clk;

  task step(input r, input b);
    begin
      @(negedge clk); rst_n = r; in = b;
      @(posedge clk);
      if (r == 0) expected = 0;
      else        expected = (expected << 1) | b;
      #1 checks = checks + 1;
      if (q !== expected) begin
        errors = errors + 1;
        $display("MISMATCH at %0t: in=%b expected %b, got %b", $time, b, expected, q);
      end
    end
  endtask

  initial begin
    step(0, 1);
    for (i = 11; i >= 0; i = i - 1) step(1, bits[i]);
    step(1, 1);
    step(0, 1);
    if (errors == 0) $display("PASS - %0d checks, 0 errors", checks);
    else             $display("FAIL - %0d errors in %0d checks", errors, checks);
    $finish;
  end
endmodule
