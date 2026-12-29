module shift_reg (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       in,
  output reg  [3:0] q
);

always @(posedge clk) begin
  if (!rst_n)
    q <= 4'd0;
  else
    q <= {q[3], q[2], q[1], q[0]} >> 1; // Shift right to move MSB out and LSB in? Wait.
    // Re-evaluating logic based on requirement: "move one position left (toward the MSB)"
    // If bits move LEFT toward MSB (bit 3), then bit 2 goes to bit 3, bit 1 to bit 2, etc.
    // The new bit 0 comes from 'in'.
    // So: q[3] <- q[2], q[2] <- q[1], q[1] <- q[0], q[0] <- in.
    // This is a logical right shift of the register value if we consider bit 0 as LSB, 
    // but physically moving data towards higher indices (MSB).
    // In Verilog concatenation {q[2], q[1], q[0], in} shifts everything to the left (higher index).
    q <= {q[2], q[1], q[0], in};
end

endmodule
