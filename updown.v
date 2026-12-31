`timescale 1ns/1ps
module updown (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       up,
  output reg  [3:0] q
);
  always @(posedge clk)
    if (rst_n == 0) q <= 0;
    else if (up)    q <= q + 1;
    else            q <= q - 1;
endmodule
