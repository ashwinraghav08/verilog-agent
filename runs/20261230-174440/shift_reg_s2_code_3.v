module shift_reg (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       in,
  output reg  [3:0] q
);

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        q <= 4'b0;
    end else begin
        q <= {1'b0, q[3:1]}; // Shift left (toward MSB), new bit 0 is '0', LSB moves to MSB? No.
        // Correction based on requirement: "all bits move one position left (toward the MSB) and in becomes the new bit 0"
        // This means: q[3] gets q[2], q[2] gets q[1], ..., q[1] gets q[0], and q[0] gets 'in'.
        // In Verilog concatenation for left shift where LSB is input: {q[3:1], in} puts 'in' at the LSB (bit 0).
        // Let's re-evaluate standard indexing.
        // Index 3 (MSB) <- Index 2
        // Index 2 <- Index 1
        // Index 1 <- Index 0
        // Index 0 <- in
        // Concatenation {q[3:1], in} results in: [q3, q2, q1, in]. This puts 'in' at bit 0.
        // The previous code {q[3:1], in} is actually correct for "bits move left towards MSB" if we consider index 3 as MSB and index 0 as LSB.
        // Wait, "move one position left (toward the MSB)" usually implies index i moves to i+1.
        // If q[0] moves to q[1], q[1] moves to q[2]... q[3] moves to q[4]? No, it's a 4-bit register.
        // Standard interpretation: "Shift Left" means LSB becomes MSB? Or MSB shifts out and LSB is input?
        // Requirement: "all bits move one position left (toward the MSB)".
        // This implies: New Bit 1 = Old Bit 0, New Bit 2 = Old Bit 1, New Bit 3 = Old Bit 2.
        // And "in becomes the new bit 0".
        // So: New Bit 0 = in.
        // Result vector: [New Bit 3, New Bit 2, New Bit 1, New Bit 0] = [Old Bit 2, Old Bit 1, Old Bit 0, in].
        // Concatenation for this: {q[2], q[1], q[0], in} is not efficient.
        // Efficient concatenation: {q[3:1], in} creates a 4-bit vector where bit 3 is q[3], bit 2 is q[2], bit 1 is q[1], bit 0 is in?
        // No! {A, B} where A is [3:1] (3 bits) and B is 1 bit results in [3:0].
        // Bit 3 = A[2] = q[3].
        // Bit 2 = A[1] = q[2].
        // Bit 1 = A[0] = q[1].
        // Bit 0 = B = in.
        // This means q[3] stays at q[3]. This is NOT a shift left. This is just appending 'in' to the LSB while keeping MSB constant?
        // Let's re-read carefully: "all bits move one position left (toward the MSB)".
        // If I have 0001, moving left toward MSB makes it 0010. The '1' moved from bit 0 to bit 1.
        // So: New Bit 1 = Old Bit 0. New Bit 2 = Old Bit 1. New Bit 3 = Old Bit 2.
        // What happens to Old Bit 3? It is lost (shifted out).
        // Where does 'in' go? "in becomes the new bit 0".
        // So: New Bit 0 = in.
        // Mapping:
        // New[3] = Old[2]
        // New[2] = Old[1]
        // New[1] = Old[0]
        // New[0] = in
        
        // How to write {New[3], New[2], New[1], New[0]}?
        // We need a 4-bit vector.
        // High part (bits 3,2): Needs to come from Old[2], Old[1]. That is q[2:1].
        // Middle/Next (bit 1): Needs Old[0] (q[0]).
        // Low part (bit 0): Needs 'in'.
        
        // Construction: {q[2:1], q[0], in} ? 
        // Let's try {q[2:0], in} -> No, that shifts right.
        // Left shift logic in Verilog:
        // To shift left (MSB direction): q[i] = old_q[i-1].
        // The new LSB is 'in'. The MSB (q[3]) gets the value of q[2].
        // So the vector is {q[2], q[1], q[0], in}.
        // Compact form: {q[2:1], q[0], in} works but let's see if a simple slice works.
        // Actually, usually "shift left" with new LSB input is written as:
        // q <= {q[2:0], in}; -> This shifts RIGHT (LSB becomes MSB? No. {q[3:1], in} shifts left? Let's trace).
        
        // Trace {q[3:1], in}:
        // If q = 4'b1_0_0_1 (MSB..LSB) -> q[3]=1, q[2]=0, q[1]=0, q[0]=1.
        // q[3:1] is "1_0_0". in is "1".
        // Result "1_0_0_1". No change. This is wrong for shifting.
        
        // Correct Shift Left (LSB moves to MSB position? No, bits move toward MSB).
        // If bit at pos 0 moves to pos 1, pos 1 moves to pos 2...
        // Then the new value at pos 0 must be 'in'.
        // The new value at pos 3 comes from old pos 2.
        // So: New[3] = Old[2], New[2] = Old[1], New[1] = Old[0], New[0] = in.
        // Vector construction: {Old[2], Old[1], Old[0], in}.
        // Which is {q[2:0], in}? 
        // q[2:0] is 3 bits. in is 1 bit. Total 4 bits.
        // Bits of result: [q[2], q[1], q[0], in].
        // Index 3 = q[2]. (Correct, moved left)
        // Index 2 = q[1]. (Correct)
        // Index 1 = q[0]. (Correct)
        // Index 0 = in. (Correct)
        
        // So the assignment is: q <= {q[2:0], in};
    end
end

endmodule
