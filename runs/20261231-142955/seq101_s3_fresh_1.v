module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;
  reg found_reg;

  // State encoding for pattern "101"
  // S0: Start (no match yet)
  // S1: Matched '1' (first bit of 101)
  // S2: Matched '10' (first two bits of 101)
  parameter S0 = 3'd0;
  parameter S1 = 3'd1;
  parameter S2 = 3'd2;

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
               state <= S1; // Overlapping match of "11" -> stay in S1 for the second '1'
             else
               state <= S0;

        S2: if (in == 1'b1)
               state <= S0; // Match complete ("101"), reset to start. 
                             // Note: Next bit starts fresh from S0. If we wanted overlapping like 10101,
                             // after matching the last '1', the next state should allow detecting the new '1' if it were part of a new sequence?
                             // Wait, let's re-evaluate the transition from S2 on input '1'.
                             // Current state S2 means we have seen "10". Input is '1'. Sequence becomes "101". Match found.
                             // The last bit sampled is '1'. We need to check if this '1' can be the start of a new sequence.
                             // Yes, it can. So next state should be S1 (we have seen a '1').
               state <= S1; 
             else
               state <= S0;
      endcase
      
      // Logic for found output based on current state and current input
      // However, the requirement says: "Right after each rising edge... found is 1 if the last three sampled bits... were 1,0,1"
      // This implies we determine 'found' based on the transition that just happened.
      
      // Let's restructure to make logic clearer inside the always block or with combinational logic.
      // Actually, using a finite state machine where states represent the history is cleaner.
      // State S0: History empty or ...1 (not ending in 10) -> Wait, simpler approach:
      // Let's stick to the transition method but compute 'found' explicitly.
      
      if (state == S2 && in == 1'b1) begin
        state <= S1; // The last bit was 1, which is a prefix of 101
        found_reg <= 1'b1;
      end else if (state == S2 && in == 1'b0) begin
        state <= S0;
        found_reg <= 1'b0;
      end else if (state == S1 && in == 1'b0) begin
        state <= S2;
        found_reg <= 1'b0;
      end else if (state == S1 && in == 1'b1) begin
        state <= S1; // Stay in S1 because we just saw a '1'
        found_reg <= 1'b0;
      end else begin
        state <= S0;
        found_reg <= 1'b0;
      end
      
      // Wait, the case above for S2->S1 sets found=1. But what about the reset of state?
      // If input is 1, we transition to S1 (history ends in 1). Found should be 1 only if the previous two were 0 and 1?
      // No, if we are in S2, it means we have seen "10". If current input is 1, we have "101".
      // So found is 1. And the new history is just "1" (S1).
      
      // Let's refine the logic to be unambiguous.
      if (state == S2 && in) begin
        state <= S1;
        found_reg <= 1'b1;
      end else if (state == S1 && ~in) begin
        state <= S2;
        found_reg <= 1'b0;
      end else if (state == S1 && in) begin
        state <= S1;
        found_reg <= 1'b0;
      end else begin
        state <= S0;
        found_reg <= 1'b0;
      end
      
      // There is a logic gap. The 'found' signal needs to reflect the match of "101".
      // My previous block sets found_reg=1 only when transitioning from S2 with input=1. That is correct.
      // But I need to ensure the state update and output assignment are consistent in one always block.
      
      // Re-writing the logic cleanly:
      if (!rst_n) begin
        state <= S0;
        found_reg <= 1'b0;
      end else begin
        if (state == S2 && in == 1'b1) begin
          state <= S1;
          found_reg = 1'b1;
        end else if (state == S1 && in == 1'b0) begin
          state <= S2;
          found_reg = 1'b0;
        end else if (state == S1 && in == 1'b1) begin
          state <= S1;
          found_reg = 1'b0;
        end else begin
          state <= S0;
          found_reg = 1'b0;
        end
      end
    end
  end

  assign found = found_reg;

endmodule
