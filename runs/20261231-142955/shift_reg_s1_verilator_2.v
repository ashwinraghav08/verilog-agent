module shift_reg (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       in,
  output reg        [3:0] q
);

  always @(posedge clk) begin
    if (!rst_n)
      q <= 4'd0;
    else begin
      q[3] <= q[2];
      q[2] <= q[1];
      q[1] <= q[0];
      q[0] <= in;
    end
  end

endmodule
