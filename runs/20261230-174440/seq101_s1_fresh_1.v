module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding: 0->None, 1->'1', 2->'10', 3->'101' (Found)
  // Actually, to detect overlapping '101', we can use a counter or finite states.
  // Let's use a simple state machine with 4 states:
  // S_IDLE: No partial match (or start of pattern)
  // S_SEEN_1: Matched first '1'
  // S_SEEN_10: Matched '1' then '0'
  // S_FOUND: Matched '1', '0', '1'

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 3'd0;
    end else begin
      case (state)
        3'd0: // Start or after reset
          if (in == 1'b1)
            state <= 3'd1; // Seen '1'
          else
            state <= 3'd0; // Still nothing
        
        3'd1: // Previously saw '1'
          if (in == 1'b0)
            state <= 3'd2; // Seen '1', then '0'
          else if (in == 1'b1)
            state <= 3'd1; // Still seeing '1's, stay in '1' state (overlapping potential for next 101 starting here? No, pattern is 1-0-1. If we have 1-1, the last was 1, so we are still in state '1' effectively if we consider the window sliding).
            // Wait, logic check: 
            // Sequence: 1 -> State 1
            // Next 1 -> Last bit is 1, but previous was 1. Pattern starts with 1. So we have a new candidate start? 
            // Actually, if input is ...011, the last '1' is the start of a potential pattern.
            // If input is ...11, the second '1' is the start of a potential pattern.
            // So if in==1, we stay in state 1 (meaning "the most recent bit is 1, which could be the start").
          else
            state <= 3'd0;

        3'd2: // Previously saw '1', then '0'
          if (in == 1'b1)
            state <= 3'd3; // Matched '101'
          else if (in == 1'b0)
            state <= 3'd0; // Break in pattern, restart from scratch? 
            // If we have ...100..., the last bit is 0. Pattern starts with 1. So state becomes 0. Correct.
          else begin
            // in is undefined or something else, assume 0 if not specified, but standard logic covers 1 and 0.
            state <= 3'd0;
          end
        
        3'd3: // Matched '101'
          found = 1'b1;
          // For overlapping: 
          // If next bit is 1: sequence was 1011. The last three are 011 (no match). But wait.
          // Pattern: 1, 0, 1.
          // Input stream: 1, 0, 1, 0, 1
          // Step 1: '1' -> State 1
          // Step 2: '0' -> State 2
          // Step 3: '1' -> State 3 (Found=1). What is next state?
          // We have just seen ...101. The last bit is '1'. This '1' could be the start of a new pattern.
          // So if in==1, we should transition to State 1.
          // If in==0: sequence ...1010. Last bits are 010. No match. Previous was 10. So State 2? 
          // Let's trace: 1 -> S1. 10 -> S2. 101 -> S3 (Found).
          // Next input X. New window is 0, 1, X.
          // If X=1: Window is 0, 1, 1. No match. But the last '1' is a start of potential pattern? 
          // Yes, if we had 1, 0, 1, 0, 1.
          // Pos 3 (1st 1): S1.
          // Pos 4 (0): S2.
          // Pos 5 (1): S3 (Found). Last bit is 1. Since last bit is 1, it can start a pattern. So go to S1.
          // Pos 6 (0): From S1 (last was 1), input 0 -> S2.
          // Pos 7 (1): From S2, input 1 -> S3 (Found).
          
          if (in == 1'b1)
            state <= 3'd1;
          else
            state <= 3'd0;
            
        default:
          state <= 3'd0;
      endcase
    end
  end

  assign found = (state == 3'd3);

endmodule
