module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding: 3 bits to store the last 3 sampled bits directly
  // Since we need to check "1, 0, 1", we can just keep a shift register of length 3.
  // Let's use a simple approach: store the sequence in a 3-bit register.
  // However, a state machine or a direct comparison is more efficient for fixed patterns.
  // Given the pattern "101", we can use a 2-bit state machine representing progress.
  // State 0: Start (or matched '0' of 101)
  // State 1: Matched '1'
  // State 2: Matched '10'
  // State 3: Matched '101' (Found)

  reg [1:0] current_state;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      current_state <= 2'b00;
    end else begin
      case (current_state)
        2'b00: begin // Initial state, waiting for '1'
          if (in == 1'b1)
            current_state <= 2'b01; // Matched '1'
          else
            current_state <= 2'b00; // Matched '0', stay reset (since pattern starts with 1)
        end

        2'b01: begin // Matched first '1', waiting for '0'
          if (in == 1'b0)
            current_state <= 2'b10; // Matched '10'
          else if (in == 1'b1)
            current_state <= 2'b01; // Overlap: '11' -> last was '1', reset to state 01? No.
                                     // Wait, pattern is 1-0-1.
                                     // If we have ...1 and input is 1 -> sequence ends in 1.
                                     // The previous '1' becomes the middle bit? No.
                                     // Pattern: 1 (index t-2), 0 (index t-1), 1 (index t).
                                     // If current is 1, we check if prev was 0 and prev-prev was 1.
                                     // Let's refine logic using direct history or a cleaner state map.
        end

        2'b10: begin // Matched '10', waiting for final '1'
          if (in == 1'b1)
            current_state <= 2'b00; // Found '101'. Output will be handled separately or state indicates found.
                                     // Actually, usually we set a state to indicate "just finished".
                                     // But the requirement says: "found is 1 if the last three... were 1,0,1".
                                     // So we can just drive 'found' based on current_state transition or a specific state.
          else
            current_state <= 2'b00; // Matched '10', then got '0'. Sequence broken. Last is '0'. Reset.
        end

        default: current_state <= 2'b00;
      endcase
    end
  end

  assign found = (current_state == 2'b10 && in == 1'b1);
  
  // Wait, the logic above inside the case for state 2'b10 updates state AFTER checking.
  // Let's rewrite using a dedicated "match" flag or update state to a specific "found" state.
  // Better approach: Use states representing the length of the prefix matched so far.
  // S0: Empty (or last bit was not part of a valid start)
  // S1: Last bit was '1' (potential start of 101)
  // S2: Last two bits were '10' (potential middle of 101)
  // S3: Last three bits were '101' (Found)

  reg [1:0] state_reg;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state_reg <= 2'b00;
    else begin
      case (state_reg)
        2'b00: // No progress
          if (in == 1'b1)
            state_reg <= 2'b01; // Saw '1'
          else
            state_reg <= 2'b00; // Saw '0', no start
        2'b01: // Saw '1'
          if (in == 1'b0)
            state_reg <= 2'b10; // Saw '10'
          else if (in == 1'b1)
            state_reg <= 2'b01; // Saw '11'. The last bit is '1', so we stay in S1.
        2'b10: // Saw '10'
          if (in == 1'b1)
            state_reg <= 2'b00; // Found '101'. Reset to start for next potential match (overlap allowed).
                                 // Actually, after 101, the last bit is '1'. 
                                 // The sequence ends in '1'. So the new state should be S1 (matched '1').
                                 // Example: ...101 -> next input. If next is 0: we have 010 (no). 
                                 // If next is 1: we have 1011 -> last three are 011 (no).
                                 // Wait, overlapping: 10101.
                                 // t-2:t-1:t = 101 (Match).
                                 // t+1 input is 0. Last three become 010. No match. State should reflect "last bit 0".
                                 // If we reset to S0, it implies last bit wasn't useful. But '1' at the end IS useful.
                                 // Let's trace 10101 carefully.
                                 // Input: 1 -> S1 (matched 1)
                                 // Input: 0 -> S2 (matched 10)
                                 // Input: 1 -> Match! Output=1. Last bits are 0,1. 
                                 // The last bit is 1. So we should transition to S1? 
                                 // If next input is 0: Sequence was 1010. Last three: 010. No match.
                                 // If next input is 1: Sequence was 10101. Last three: 011? No.
                                 // Let's re-evaluate "Last three sampled bits".
                                 // We need a shift register of depth 3.
        
        default: state_reg <= 2'b00;
      endcase
    end
  end

  // Since state machine logic for overlapping is tricky without explicit history,
  // let's use a 3-bit shift register approach which is foolproof.
  
  reg [2:0] history; // Holds bits b(t-2), b(t-1), b(t)
  assign found = (history == 3'b101);

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      history <= 3'b000;
    end else begin
      // Shift left: drop oldest, shift middle, push new.
      // We want to check the pattern formed by current input and previous two.
      // Let's define history as [prev_prev, prev_curr, curr].
      // On rising edge:
      // history[2] = old history[1] (the bit from 2 clocks ago)
      // history[1] = old history[0] (the bit from 1 clock ago)
      // history[0] = in (current bit)
      
      if (!rst_n)
        history <= 3'b000;
      else begin
        history <= {history[1], history[0], in};
      end
    end
  end

endmodule
