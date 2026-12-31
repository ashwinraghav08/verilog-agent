`timescale 1ns/1ps
module tb;
  reg clk = 0, rst_n = 0, up = 0;
  wire [3:0] q;
  integer expected = 0, i, checks = 0, errors = 0;

  updown dut (.clk(clk), .rst_n(rst_n), .up(up), .q(q));
  always #5 clk = ~clk;

  task step(input r, input u);
    begin
      @(negedge clk); rst_n = r; up = u;
      @(posedge clk);
      if (r == 0)              expected = 0;
      else if (u == 1)         expected = (expected == 15) ? 0 : expected + 1;
      else                     expected = (expected == 0) ? 15 : expected - 1;
      #1 checks = checks + 1;
      if (q !== expected[3:0]) begin
        errors = errors + 1;
        $display("MISMATCH at %0t: rst_n=%b up=%b, expected q=%0d, got q=%0d",
                 $time, r, u, expected, q);
      end
    end
  endtask

  initial begin
    step(0, 1);
    for (i = 0; i < 18; i = i + 1) step(1, 1);
    for (i = 0; i < 20; i = i + 1) step(1, 0);
    step(0, 1); step(0, 0);
    for (i = 0; i < 60; i = i + 1) step(1, $random);
    if (errors == 0) $display("PASS - %0d checks, 0 errors", checks);
    else             $display("FAIL - %0d errors in %0d checks", errors, checks);
    $finish;
  end
endmodule
