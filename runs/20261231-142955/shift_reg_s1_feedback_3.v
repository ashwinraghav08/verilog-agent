module shift_reg (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       in,
  output reg  [3:0] q
);

  // Synchronous reset to all zeros on next rising edge of clk when rst_n is 0
  always @(posedge clk) begin
    if (!rst_n)
      q <= 4'd0;
    else
      q <= {in, q[3:1]};
  end

endmodule
