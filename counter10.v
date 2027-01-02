`timescale 1ns/1ps
module counter10 (
  input  wire       clk,
  input  wire       rst_n,
  output reg  [3:0] q
);
  always @(posedge clk)
    if (rst_n == 0)  q <= 0;
    else if (q == 9) q <= 0;      // 9 goes back to 0
    else             q <= q + 1;
endmodule
