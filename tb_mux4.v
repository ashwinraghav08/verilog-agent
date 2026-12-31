`timescale 1ns/1ps
module tb;
  reg  [15:0] all = 0;           // {d, c, b, a}
  reg  [1:0]  sel = 0;
  wire [3:0]  y;
  reg  [3:0]  expected;
  integer i, checks = 0, errors = 0;

  mux4 dut (.a(all[3:0]), .b(all[7:4]), .c(all[11:8]), .d(all[15:12]), .sel(sel), .y(y));

  initial begin
    for (i = 0; i < 100; i = i + 1) begin
      all = (i < 4) ? 16'hD7A1 : $random;
      sel = (i < 4) ? i : $random;
      #5;
      expected = all >> (4 * sel);
      checks = checks + 1;
      if (y !== expected) begin
        errors = errors + 1;
        $display("MISMATCH at %0t: a=%h b=%h c=%h d=%h sel=%0d, expected y=%h, got y=%h",
                 $time, all[3:0], all[7:4], all[11:8], all[15:12], sel, expected, y);
      end
    end
    if (errors == 0) $display("PASS - %0d checks, 0 errors", checks);
    else             $display("FAIL - %0d errors in %0d checks", errors, checks);
    $finish;
  end
endmodule
