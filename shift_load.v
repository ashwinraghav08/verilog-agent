`timescale 1ns/1ps
module shift_load (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       load,
  input  wire [3:0] d,
  input  wire       in,
  output reg  [3:0] q
);
  always @(posedge clk)
    if (rst_n == 0) q <= 0;
    else if (load)  q <= d;               // take all 4 bits at once
    else            q <= {q[2:0], in};    // otherwise shift left
endmodule
