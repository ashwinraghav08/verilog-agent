module shift_reg (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       in,
  output reg        [3:0] q
);

always @(posedge clk or negedge rst_n) begin
  if (!rst_n) begin
    q <= 4'b0;
  end else begin
    // Shift left (toward MSB): q[3] <- q[2], q[2] <- q[1], q[1] <- q[0], q[0] <- in
    q <= {q[2:0], in};
  end
end

endmodule
