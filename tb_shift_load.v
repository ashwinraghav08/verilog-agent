`timescale 1ns/1ps
module tb;
  reg clk = 0, rst_n = 0, load = 0, in = 0;
  reg  [3:0] d = 0;
  wire [3:0] q;
  integer expected = 0;
  integer i, checks = 0, errors = 0;

  shift_load dut (.clk(clk), .rst_n(rst_n), .load(load), .d(d), .in(in), .q(q));
  always #5 clk = ~clk;

  task step(input r, input l, input [3:0] v, input b);
    begin
      @(negedge clk); rst_n = r; load = l; d = v; in = b;
      @(posedge clk);
      if (r == 0)      expected = 0;
      else if (l == 1) expected = v;
      else             expected = (expected * 2 + b) % 16;
      #1 checks = checks + 1;
      if (q !== expected[3:0]) begin
        errors = errors + 1;
        $display("MISMATCH at %0t: rst_n=%b load=%b d=%b in=%b, expected q=%b, got q=%b",
                 $time, r, l, v, b, expected[3:0], q);
      end
    end
  endtask

  initial begin
    step(0, 1, 4'b1111, 1);
    step(1, 1, 4'b1001, 1);
    for (i = 0; i < 6; i = i + 1) step(1, 0, 4'b1111, i[0]);
    step(0, 1, 4'b1010, 1);
    for (i = 0; i < 100; i = i + 1) step(1, $random, $random, $random);
    if (errors == 0) $display("PASS - %0d checks, 0 errors", checks);
    else             $display("FAIL - %0d errors in %0d checks", errors, checks);
    $finish;
  end
endmodule
