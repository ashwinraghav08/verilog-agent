`timescale 1ns/1ps
module edge_detect (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output reg  pulse
);
  reg prev;                      // what in was last clock

  always @(posedge clk)
    if (rst_n == 0) begin
      prev  <= 0;
      pulse <= 0;
    end else begin
      pulse <= in & ~prev;       // 1 now, 0 before
      prev  <= in;
    end
endmodule
