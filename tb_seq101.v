`timescale 1ns/1ps
module tb;
  reg clk = 0, rst_n = 0, in = 0;
  wire found;
  reg [2:0] last3 = 0;
  reg [15:0] bits = 16'b1010_1001_1011_0101;
  integer i, checks = 0, errors = 0;

  seq101 dut (.clk(clk), .rst_n(rst_n), .in(in), .found(found));
  always #5 clk = ~clk;

  task step(input r, input b);
    begin
      @(negedge clk); rst_n = r; in = b;
      @(posedge clk);
      if (r == 0) last3 = 0;
      else        last3 = {last3[1:0], b};
      #1 checks = checks + 1;
      if (found !== (last3 == 3'b101)) begin
        errors = errors + 1;
        $display("MISMATCH at %0t: last 3 bits were %b, expected found=%b, got found=%b",
                 $time, last3, (last3 == 3'b101), found);
      end
    end
  endtask

  initial begin
    step(0, 0);
    for (i = 15; i >= 0; i = i - 1) step(1, bits[i]);
    step(0, 0);
    step(1, 1); step(1, 0); step(0, 1); step(1, 1);
    for (i = 0; i < 100; i = i + 1) step(1, $random);
    if (errors == 0) $display("PASS - %0d checks, 0 errors", checks);
    else             $display("FAIL - %0d errors in %0d checks", errors, checks);
    $finish;
  end
endmodule
