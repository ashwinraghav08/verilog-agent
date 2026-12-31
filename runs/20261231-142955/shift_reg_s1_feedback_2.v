module shift_reg (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       in,
  output reg        q
);

  // Synchronous reset to all zeros on next rising edge of clk when rst_n is 0
  always @(posedge clk) begin
    if (!rst_n)
      q <= 1'd0;
    else
      q <= {q[0], q};
  end

endmodule
