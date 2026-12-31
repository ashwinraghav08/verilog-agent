`timescale 1ns/1ps
module tb;
  reg clk = 0, rst_n = 0, in = 0;
  wire pulse;
  reg [1:0] last2 = 0;           // previous and newest sampled bits
  reg [15:0] bits = 16'b0011_1010_0110_1111;
  integer i, checks = 0, errors = 0;

  edge_detect dut (.clk(clk), .rst_n(rst_n), .in(in), .pulse(pulse));
  always #5 clk = ~clk;

  task step(input r, input b);
    begin
      @(negedge clk); rst_n = r; in = b;
      @(posedge clk);
      if (r == 0) last2 = 0;
      else        last2 = {last2[0], b};
      #1 checks = checks + 1;
      if (pulse !== (last2 == 2'b01)) begin
        errors = errors + 1;
        $display("MISMATCH at %0t: rst_n=%b, previous in=%b, in=%b, expected pulse=%b, got pulse=%b",
                 $time, r, last2[1], b, (last2 == 2'b01), pulse);
      end
    end
  endtask

  initial begin
    step(0, 1); step(0, 0);
    for (i = 15; i >= 0; i = i - 1) step(1, bits[i]);
    step(0, 1); step(1, 1); step(1, 1);
    for (i = 0; i < 100; i = i + 1) step(1, $random);
    if (errors == 0) $display("PASS - %0d checks, 0 errors", checks);
    else             $display("FAIL - %0d errors in %0d checks", errors, checks);
    $finish;
  end
endmodule
