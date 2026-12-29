`timescale 1ns/1ps
module shift_reg (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       in,
  output reg  [3:0] q
);
  always @(posedge clk)
    if (rst_n == 0) q <= 4'b0000;
    else            q <= {in, q[3:1]};
endmodule
