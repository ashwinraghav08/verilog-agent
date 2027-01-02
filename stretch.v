`timescale 1ns/1ps
module stretch (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire out
);
  reg [1:0] left;                         // clocks still to stay on

  always @(posedge clk)
    if (rst_n == 0)     left <= 0;
    else if (in)        left <= 3;
    else if (left != 0) left <= left - 1;

  assign out = (left != 0);
endmodule
