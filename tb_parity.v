`timescale 1ns/1ps
module tb;
  reg clk = 0, rst_n = 0, in = 0;
  wire odd;
  integer ones = 0;              // 1s since reset
  integer i, checks = 0, errors = 0;

  parity dut (.clk(clk), .rst_n(rst_n), .in(in), .odd(odd));
  always #5 clk = ~clk;

  task step(input r, input b);
    begin
      @(negedge clk); rst_n = r; in = b;
      @(posedge clk);
      if (r == 0) ones = 0; else ones = ones + b;
      #1 checks = checks + 1;
      if (odd !== ones[0]) begin
        errors = errors + 1;
        $display("MISMATCH at %0t: rst_n=%b in=%b, 1s since reset=%0d, expected odd=%b, got odd=%b",
                 $time, r, b, ones, ones[0], odd);
      end
    end
  endtask

  initial begin
    step(0, 1);
    step(1, 1); step(1, 0); step(1, 1); step(1, 1);
    step(0, 1); step(1, 0);
    for (i = 0; i < 100; i = i + 1) step(1, $random);
    if (errors == 0) $display("PASS - %0d checks, 0 errors", checks);
    else             $display("FAIL - %0d errors in %0d checks", errors, checks);
    $finish;
  end
endmodule
