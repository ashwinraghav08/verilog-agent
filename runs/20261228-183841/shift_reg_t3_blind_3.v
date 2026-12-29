module shift_reg (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       in,
  output reg  [3:0] q
);

always @(posedge clk or negedge rst_n) begin
  if (!rst_n)
    q <= 4'b0000;
  else
    q <= {q[3:1], in};
end

endmodule
