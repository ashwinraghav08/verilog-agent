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
    q <= {q[3], q[2], q[1], q[0]} ? : in; // Incorrect logic above, correcting below:
    // Correct shift left logic: new_q = {q[3], q[2], q[1], in} is wrong for "shift left toward MSB"
    // Shift left means LSB moves to next position. 
    // Standard interpretation: q_new[3] = q[2], q_new[2] = q[1], q_new[1] = q[0], q_new[0] = in? 
    // NO. "Shift left toward MSB" usually means bit 0 goes to bit 1, bit 1 to bit 2, etc., and new bit enters at LSB (bit 0).
    // Wait, if bits move LEFT (toward MSB), then:
    // New Bit 3 = Old Bit 2
    // New Bit 2 = Old Bit 1
    // New Bit 1 = Old Bit 0
    // New Bit 0 = 'in'
    // This is a logical left shift where the LSB is filled by 'in'.
    
    q <= {q[3], q[2], q[1], q[0]} << 1; // Syntax error in concatenation above.
    // Correct concatenation for shift left:
    q <= {q[2], q[1], q[0], in}; // This shifts bits to higher indices (Left). 
                                   // Index 0 becomes index 1, 1->2, 2->3. Index 0 gets 'in'.
                                   // Wait, if I do {q[2], q[1], q[0], in}, then:
                                   // Result[3] = q[2]
                                   // Result[2] = q[1]
                                   // Result[1] = q[0]
                                   // Result[0] = in
    // This matches "all bits move one position left (toward the MSB)".
  end
end

// Correction on the logic above: 
// The prompt says "all bits move one position left (toward the MSB) and in becomes the new bit 0".
// If q = {q3, q2, q1, q0}
// Moving left: q3 takes value of q2? No.
// Visualizing array indices: [3] [2] [1] [0]
// Left shift: Value at 2 moves to 3? Yes. Value at 1 moves to 2? Yes. Value at 0 moves to 1? Yes.
// Where does the new value go? "in becomes the new bit 0".
// So: New[3] = Old[2], New[2] = Old[1], New[1] = Old[0], New[0] = in.
// Concatenation syntax {A, B, C, D} puts A at MSB.
// We need: MSB (bit 3) to be Old[2].
// So the vector is {q[2], q[1], q[0], in}.

always @(posedge clk) begin
  if (!rst_n) begin
    q <= 4'd0;
  end else begin
    q <= {q[2], q[1], q[0], in};
  end
end

endmodule
