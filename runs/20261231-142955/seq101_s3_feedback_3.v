module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;
  reg       found_reg;

  // State encoding
  // S0: No match / Start
  // S1: Matched '1' (first bit of 101)
  // S2: Matched '10' (first two bits of 101)
  parameter S0 = 3'd0;
  parameter S1 = 3'd1;
  parameter S2 = 3'd2;

  // Sequential logic for state machine on clock edge
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= S0;
    else begin
      case (state)
        S0: if (in == 1'b1)
               state <= S1;
             else
               state <= S0;

        S1: if (in == 1'b0)
               state <= S2;
             else if (in == 1'b1)
               state <= S1; // Overlapping '1' keeps us in S1

        S2: if (in == 1'b1)
               state <= S1; // Match complete, new sequence starts with this '1'
             else
               state <= S0;
      endcase
    end
  end

  // Combinational logic to determine output based on current state and input
  // The match is detected exactly when the input bit completes the pattern '101'
  // which corresponds to transitioning INTO state S2 from S1, or simply being in S2
  // while the current input was the final '1'.
  // However, since state updates on the clock edge, we must check if the new state is S2.
  // But wait, my previous transition logic for S2->S1 upon seeing '1' meant:
  // If I am in S2 and see a '1', the sequence 1-0-1 is complete. The new state becomes S1 (for potential overlap).
  // So, the condition "last 3 bits were 1,0,1" is true exactly when the transition happens from S1 to S2?
  // No. Let's trace:
  // Seq: 1 -> state becomes S1. Found=0.
  // Seq: 1,0 -> state becomes S2. Found=0.
  // Seq: 1,0,1 -> Input is 1. Current state was S2. Transition happens. New state becomes S1.
  // The pattern is complete at the moment we receive the final '1'.
  // At that specific clock edge, the input `in` is 1, and the previous state was S2.
  
  always @(*) begin
    found_reg = 1'b0;
    if (state == S1 && in == 1'b1) 
      found_reg = 1'b1; // This logic is wrong because state is updated after this block or concurrently?
                        // Actually, in the above architecture, `state` holds the value from the PREVIOUS clock cycle.
                        // So if we just finished a sequence, we are still in S2 at the beginning of this always@(*) block?
                        // Let's re-evaluate the timing.
  end

  // Correct Logic Reconstruction:
  // We need to detect the pattern 1-0-1.
  // State S1 means we have seen '1'.
  // State S2 means we have seen '1','0'.
  // When we are in S2 and input is '1', we have seen '1','0','1'. This is a match.
  // The state transition happens simultaneously: S2 -> S1 (for overlapping).
  // So, at the rising edge where the match occurs:
  //   - Previous State = S2
  //   - Current Input = 1
  //   - Next State = S1
  // Therefore, `found` should be high when `state == S2` and `in == 1'b1`.

  assign found = (state == S2 && in == 1'b1) ? 1'b1 : 1'b0;

endmodule
