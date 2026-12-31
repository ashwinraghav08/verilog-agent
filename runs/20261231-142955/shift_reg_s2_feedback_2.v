module shift_reg (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       in,
  output reg  [3:0] q
);

always @(posedge clk) begin
  if (!rst_n) begin
    q <= 4'd0;
  end else begin
    // Shift left (toward MSB): new bit at LSB is 'in'
    // {q[2:0], in} creates a 4-bit vector where q[3] gets old q[2], etc.
    // However, the requirement says "move one position left... and in becomes the new bit 0".
    // In standard bit ordering [3:0], moving "left" towards MSB usually means:
    // New q[3] = old q[2], New q[2] = old q[1], New q[1] = old q[0], New q[0] = in.
    // This is achieved by concatenation {q[2:0], in}.
    q <= {q[2:0], in};
  end
end

endmodule
