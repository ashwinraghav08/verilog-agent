`timescale 1ns/1ps
module tb;
  reg clk = 0, rst_n = 0;
  wire [3:0] q;
  integer clocks = 0;            // clocks since reset
  integer i, checks = 0, errors = 0;

  counter10 dut (.clk(clk), .rst_n(rst_n), .q(q));
  always #5 clk = ~clk;

  task step(input r);
    begin
      @(negedge clk); rst_n = r;
      @(posedge clk);
      if (r == 0) clocks = 0; else clocks = clocks + 1;
      #1 checks = checks + 1;
      if ({28'd0, q} !== (clocks % 10)) begin
        errors = errors + 1;
        $display("MISMATCH at %0t: rst_n=%b, clock %0d after reset, expected q=%0d, got q=%0d",
                 $time, r, clocks, clocks % 10, q);
      end
    end
  endtask

  initial begin
    step(0);
    for (i = 0; i < 35; i = i + 1) step(1);
    step(0); step(0);
    for (i = 0; i < 13; i = i + 1) step(1);
    if (errors == 0) $display("PASS - %0d checks, 0 errors", checks);
    else             $display("FAIL - %0d errors in %0d checks", errors, checks);
    $finish;
  end
endmodule
