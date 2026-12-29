`timescale 1ns/1ps
module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);
  localparam S0 = 2'd0, S1 = 2'd1, S2 = 2'd2, S3 = 2'd3;
  reg [1:0] state;

  always @(posedge clk)
    if (rst_n == 0) state <= S0;
    else case (state)
      S0: if (in) state <= S1; else state <= S0;
      S1: if (in) state <= S1; else state <= S2;
      S2: if (in) state <= S3; else state <= S0;
      S3: if (in) state <= S1; else state <= S2;
    endcase

  assign found = (state == S3);
endmodule
