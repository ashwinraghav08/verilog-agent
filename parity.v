`timescale 1ns/1ps
module parity (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output reg  odd
);
  always @(posedge clk)
    if (rst_n == 0) odd <= 0;
    else if (in)    odd <= ~odd;          // each 1 flips it
endmodule
