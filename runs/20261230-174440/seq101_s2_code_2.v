module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

reg [2:0] state; // 3-bit state machine to track the sequence history

// State definitions:
// S_IDLE: No relevant bits seen yet (or sequence broken) - represents "..."
// S_SEEN1: Last bit was '1' - represents "...1"
// S_SEEN10: Last two bits were '1', '0' - represents "...10"

always @(posedge clk or negedge rst_n) begin
  if (!rst_n) begin
    state <= 3'b0; // Reset to Idle
  end else begin
    case (state)
      3'b0: // S_IDLE
        if (in == 1'b1)
          state <= 3'b1; // Transition to S_SEEN1
        else
          state <= 3'b0; // Stay in S_IDLE
        
      3'b1: // S_SEEN1 (History: ...1)
        if (in == 1'b0)
          state <= 3'b2; // Transition to S_SEEN10 (History: ...10)
        else if (in == 1'b1)
          state <= 3'b1; // Stay in S_SEEN1 (History: ...11, last bit is '1')
        else
          state <= 3'b0; // Reset
        
      3'b2: // S_SEEN10 (History: ...10)
        if (in == 1'b1)
          state <= 3'b2; // Match found! Keep in S_SEEN10 for overlap potential? 
                          // Wait, if we have ...101, the last bit is '1'. 
                          // For overlapping "10101", after the first match (indices 0,1,2),
                          // index 3 is '0', going to state S_SEEN10.
                          // Index 4 is '1'. From S_SEEN10 ('...10') + '1' -> Match.
                          // So if we just matched (...10) + '1', the new history ends in '1'.
                          // But for the NEXT potential match, we need the pattern to start with '1'.
                          // If current input was '1' (completing 101), the new last bit is '1'.
                          // So we should go to S_SEEN1? 
                          // Let's re-evaluate logic for overlap.
                          // Pattern: 1, 0, 1.
                          // State S_SEEN10 represents having seen "1, 0".
                          // If next is '1': We have "1, 0, 1". Match found.
                          // What is the state for the NEXT step?
                          // The new last bit is '1'. Does this start a new sequence? Yes.
                          // So we go to S_SEEN1. This allows detecting "10101" correctly:
                          // ... -> 1 (S1) -> 0 (S2) -> 1 (Match, go to S1 because last bit is 1) 
                          // -> 0 (S2) -> 1 (Match).
          state <= 3'b1; 
        else if (in == 1'b0)
          state <= 3'b2; // History ...100 -> Last two are 0,0? No.
                          // If we have "1,0" and see '0', history is "1,0,0".
                          // The last bit is '0'. The second to last is '0'.
                          // We need "1,0" to be the prefix. Here we don't have it ending in 1.
                          // So we must reset to S_IDLE? 
                          // Wait, if input is 0, the sequence "101" is broken.
                          // The last bit is 0. Can a '1' start a new sequence immediately? Yes.
                          // So if we see '0', the history becomes "...0".
                          // If the next bit is '1', we go to S_SEEN1.
                          // So from S_SEEN10, if in==0: state <= S_IDLE (3'b0).
          state <= 3'b0; 
        else
          state <= 3'b0; // Should not happen given logic above, but safety check
    endcase
  end
end

assign found = (state == 3'b2) ? 1'b1 : 1'b0;

// Logic Correction Explanation:
// State 0: Idle. Need '1' to move to 1.
// State 1: Saw '1'. If next is '0', go to 2. If next is '1', stay in 1 (last bit is 1).
// State 2: Saw '1,0'. If next is '1', Match found! New last bit is '1'. 
//          Since the pattern starts with '1', and our last bit is '1', we transition to State 1.
//          This enables overlap: ...1,0,1 (State 2->1) -> 0 (State 2) -> 1 (Match).
//          If next is '0' after "1,0": History is "1,0,0". Last bit is '0'. 
//          We need a '1' to start the sequence. So we go to State 0.

endmodule
