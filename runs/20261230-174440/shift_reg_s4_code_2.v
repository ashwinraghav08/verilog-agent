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
        q <= {1'b0, q[3:1]}; // Shift left (toward MSB), new LSB is 0? 
        // Wait, re-reading requirement: "in becomes the new bit 0".
        // Standard shift left: q[3] <- q[2], q[2] <- q[1], q[1] <- q[0], q[0] <- in.
        // In Verilog concatenation {MSB..., LSB}, shifting left means pushing bits up.
        // Example: q = 4'b0010. Shift left -> 010?. The new LSB (bit 0) should be 'in'.
        // So the pattern is: {q[2], q[1], q[0], in} ?? No, that's not shifting all bits.
        // Correct logic for "all bits move one position left (toward MSB)":
        // New Bit 3 = Old Bit 2
        // New Bit 2 = Old Bit 1
        // New Bit 1 = Old Bit 0
        // New Bit 0 = in
        // This is equivalent to: q <= {q[2], q[1], q[0], in}; 
        // BUT usually "shift left" implies the empty spot at LSB is filled by input, and bits move towards MSB.
        // Let's re-verify the concatenation syntax for shift left.
        // If I have 4'b0001 and shift left to get 001x, where x=in.
        // The bits 0,1,2 move to 1,2,3. Bit 0 is lost? No, bit 0 moves to bit 1.
        // So: New q[3] = Old q[2]. New q[2] = Old q[1]. New q[1] = Old q[0]. New q[0] = in.
        // Concatenation order: {MSB, ..., LSB}.
        // We need the new MSB (bit 3) to be old bit 2.
        // So we take bits [2:0], then append 'in'.
        // Result: {q[2], q[1], q[0], in}.
        
        // WAIT. The previous thought process had a flaw in standard shift register terminology vs implementation.
        // "Shift left" usually means data flows towards the Most Significant Bit.
        // If I have 4'b0001 (LSB is right). Shifting left makes it 0010.
        // The bit at index 0 moves to index 1. The bit at index 2 moves to index 3.
        // The new bit at index 0 comes from 'in'.
        // So the vector construction should be: {q[2], q[1], q[0], in}.
        
        // HOWEVER, looking at the previous "wrong" code I generated mentally or in the first turn:
        // I wrote `q <= {q[3:1], in};`. 
        // Let's trace {q[3:1], in}:
        // If q = 4'b0010 (q[3]=0, q[2]=0, q[1]=1, q[0]=0).
        // q[3:1] is 001. Append in -> 001x. This results in bit 3 being 0, bit 2 being 0, bit 1 being 1.
        // Effectively: New q[3] = Old q[2]? No. {q[3], q[2], q[1]} puts old q[3] into new q[3].
        // That is a shift RIGHT (towards LSB).
        // To shift LEFT (towards MSB), the old LSB moves to the next position up, and the MSB is discarded (or filled if we had 5 bits).
        // But here we are filling bit 0 with 'in'. 
        // So: Old q[0] -> New q[1]. Old q[1] -> New q[2]. Old q[2] -> New q[3].
        // This requires taking {q[2], q[1], q[0]} and shifting them up, then putting 'in' at the bottom?
        // No, if I put 'in' at the bottom (LSB), and shift others up:
        // New q[3] = Old q[2]
        // New q[2] = Old q[1]
        // New q[1] = Old q[0]
        // New q[0] = in
        // How to write this as concatenation?
        // We need the sequence [Old q[2], Old q[1], Old q[0], in].
        // Which is {q[2:0], in}.
        
        // Let's re-read the first turn's code: `q <= {q[3:1], in};`
        // If q = 4'b0010. q[3]=0, q[2]=0, q[1]=1, q[0]=0.
        // q[3:1] is 001. 
        // Result = 001 + in. 
        // If in=0 -> 0010. Bit 3 is 0 (was 0). Bit 2 is 0 (was 0). Bit 1 is 1 (was 1).
        // This preserved the MSB. That is a shift RIGHT.
        
        // The user said "all bits move one position left (toward the MSB)".
        // This means: q[3] gets q[2]'s value, q[2] gets q[1], q[1] gets q[0].
        // And q[0] gets 'in'.
        // So the new q[3] must be the old q[2].
        // The concatenation {A, B} puts A as MSB.
        // We want MSB (bit 3) to be old bit 2.
        // So we need {q[2], q[1], q[0], in}.
        
        // My first code was: `q <= {q[3:1], in};` -> This is WRONG. It shifts right.
        // Correction: `q <= {q[2], q[1], q[0], in};` OR simply `q <= {{q[2]}, q[1:0], in}`? 
        // Actually, simpler logic: Shift left means the vector rotates/tuples such that lower indices move to higher indices.
        // In Verilog concatenation `{a, b}`, `a` is the high part.
        // To shift left: High bits come from lower bits of current q.
        // New q[3] = Old q[2].
        // So we take bits [2:0] of q, which are {q[2], q[1], q[0]}.
        // Then append `in` at the LSB position?
        // If I do `{q[2:0], in}`, the result is 4 bits: {q[2], q[1], q[0], in}.
        // Index 3 becomes q[2]. Index 2 becomes q[1]. Index 1 becomes q[0]. Index 0 becomes in.
        // This matches "move one position left".
        
        // Let's double check the previous error. 
        // Previous: `q <= {q[3:1], in}` -> Bits [3,2,1] followed by in.
        // New 3 = Old 3. (Shift Right).
        // Correct: New 3 = Old 2.
        // So we must exclude Old 3 and shift everything down an index? No, shift up.
        // We need to drop the MSB (or let it go unused if we were shifting into a larger register, but here width is fixed).
        // The problem says "all bits move... toward MSB". 
        // So Old 2 -> New 3. Old 1 -> New 2. Old 0 -> New 1. In -> New 0.
        // This confirms the pattern: {q[2], q[1], q[0], in}.

        q <= {q[2], q[1], q[0], in};
    end
end

endmodule
