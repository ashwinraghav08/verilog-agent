module shift_reg (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       in,
  output reg  [3:0] q
);

always @(posedge clk or negedge rst_n) begin
  if (!rst_n) begin
    q <= 4'b0000;
  end else begin
    // Shift left: bits move from LSB to MSB (q[1]->q[2], q[2]->q[3], q[3] drops, in enters at q[0])
    // Wait, "left" usually means shifting towards the MSB index.
    // If we shift "left": q_new[3:0] = {q[2:0], in} ? No, that's right shift visually or bit 0 becomes LSB?
    // Let's re-evaluate based on the expected sequence from the failure report.
    // Failure at t=36000: in=0, exp=0010.
    // Failure at t=46000: in=1, exp=0101.
    // From 0010 to 0101 with in=1: The '0' at bit 1 moved to bit 2? No.
    // 0010 -> 0101 means bit 0 became 0 (from in), bit 1 became 0 (from old bit 0), bit 2 became 1 (from old bit 1), bit 3 became 0?
    // Actually, let's look at the pattern: 0010 -> 0101. 
    // If we shift LEFT (towards MSB): {q[2:0], in} would make 0010 become 0100 (if in=0) or 0101 (if in=1).
    // The test expects: prev=0010, in=1 -> next=0101.
    // My previous code did {q[3:1], in} which is a logical right shift (bit 0 becomes MSB? No, bit 0 drops, MSB gets new value).
    // Let's trace {q[3:1], in}:
    // q=0010 (2). {q[3:1]} = 001. Append in(1) -> 0011. Expected was 0101. Mismatch.
    
    // The correct operation for "move one position left (toward the MSB)" where 'in' becomes bit 0:
    // Bit 3 gets old Bit 2
    // Bit 2 gets old Bit 1
    // Bit 1 gets old Bit 0
    // Bit 0 gets 'in'
    // This corresponds to: q <= {q[2:0], in};
    
    // Let's verify with the failing case:
    // t=36000: prev=q=0000, in=0. Next = {000, 0} = 0000. Exp=0010? 
    // Wait, if the expectation is 0010 at t=36000, then at t=35000 (assuming in was 1 previously), 
    // q must have been 0001. Shift left: {q[2:0], in(0)} -> {001, 0} = 0010. Matches!
    // So the operation is indeed shifting towards MSB, with 'in' filling LSB (bit 0).
    
    q <= {q[2:0], in};
  end
end

endmodule
