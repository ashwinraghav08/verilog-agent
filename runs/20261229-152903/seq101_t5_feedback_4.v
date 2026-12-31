module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding:
  // 3'b000: Start (expecting '1')
  // 3'b001: Matched '1' (expecting '0')
  // 3'b010: Matched '10' (expecting '1' to complete)
  // 3'b011: Matched '101' (Sequence found, last bit was '1', allowing overlap)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= 3'b000;
    else begin
      case (state)
        3'b000: // Expecting '1'
          if (in == 1'b1)
            state <= 3'b001;
          else
            state <= 3'b000;

        3'b001: // Matched '1', expecting '0'
          if (in == 1'b0)
            state <= 3'b010;
          else if (in == 1'b1)
            state <= 3'b001; // Overlap on '1'
          else
            state <= 3'b000;

        3'b010: // Matched '10', expecting '1' to complete
          if (in == 1'b1)
            state <= 3'b011; // Sequence found, move to "found" state
          else
            state <= 3'b000;

        3'b011: // Matched '101', sequence found. Last bit was '1'.
                 // Next cycle logic will handle transition based on next input.
                 if (in == 1'b1)
                   state <= 3'b001; // Overlap: last bit is '1', so we are in "matched 1" state
                 else if (in == 1'b0)
                   state <= 3'b000; // Mismatch after '1': "10" -> reset to start? No, "x01" fails. 
                                     // Actually if we had 101 and get 0, the sequence is broken. 
                                     // Last two bits are 10. So we should go to state for "matched 10"? 
                                     // Wait, input was 0. Sequence so far: ...1010. 
                                     // The last bit is 0. We need a '1' before that to make "10". 
                                     // So if we see 0 after 101, the last two bits are not "10" (they are "01" or just "0").
                                     // Actually, let's re-evaluate the transition from 3'b011 with input 0.
                                     // Previous state was 010 (matched 10). Input was 1 -> became 011 (found).
                                     // Now input is 0. The stream ends in ...1010. 
                                     // We need to detect "101". The suffix is "0". Does this help? No.
                                     // So we go back to start? Or do we have a partial match?
                                     // If the stream was 1010, the last bit is 0. To get "101", we need a preceding '1'.
                                     // The '0' breaks the pattern. We are effectively at state 0 (expecting 1).
                                     // Wait, if input is 0, and previous was 101... 
                                     // Let's trace: ... -> 101 (found) -> next bit 0.
                                     // Current suffix "0". No prefix of "101" matches "0". Go to 000.
                 else
                   state <= 3'b000;
          else
            state <= 3'b000;
      endcase
    end
  end

  assign found = (state == 3'b011);

endmodule
