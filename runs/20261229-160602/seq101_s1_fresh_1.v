module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding: 2'b00 = S0 (start), 2'b01 = S1 (saw 1), 2'b10 = S2 (saw 1,0)
  // We use a 3-bit state to easily handle overlaps without extra logic complexity if needed,
  // but a simple 2-state machine with history is sufficient. Let's use a finite state machine approach.
  // States:
  // 0: S0 (Initial, expecting 1)
  // 1: S1 (Matched '1', next need '0')
  // 2: S2 (Matched '1,0', next need '1') -> This is the state where we have seen "1,0" and are waiting for the final '1'
  
  // Actually, let's refine for clarity and overlap handling:
  // State 0: Idle (no partial match)
  // State 1: Matched '1'
  // State 2: Matched '1, 0'
  
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= 2'b00;
    else
      case (state)
        2'b00: // Idle
          if (in == 1'b1)
            state <= 2'b01; // Transition to S1 (matched '1')
          else
            state <= 2'b00; // Stay in S0
        
        2'b01: // Matched '1', expecting '0'
          if (in == 1'b0)
            state <= 2'b10; // Transition to S2 (matched '1,0')
          else if (in == 1'b1)
            state <= 2'b01; // Overlap: the current '1' can be the start of a new sequence
          else
            state <= 2'b00; // Reset sequence
        
        2'b10: // Matched '1,0', expecting '1'
          if (in == 1'b1)
            state <= 2'b01; // Match found! Transition to S1 for potential overlap. Found flag will be set here.
          else if (in == 1'b0)
            state <= 2'b00; // Reset sequence
          else
            state <= 2'b00;
      endcase
  end

  // The output logic: found is 1 when we are in state S2 and input the final '1' that transitions us to S1.
  // However, the requirement says "Right after each rising edge...".
  // So we set found = 1 if the transition into the current cycle results in a complete match.
  // We can compute this by checking the previous state and current input.

  reg found_reg;
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      found_reg <= 1'b0;
    else begin
      case (state)
        2'b00:
          if (in == 1'b1) found_reg <= 1'b0;
          else found_reg <= 1'b0;
        
        2'b01: // Prev state was '1', current input determines next. If input is 0, we go to S2 (no match yet). If input is 1, we stay in S1 (overlap).
          if (in == 1'b0) found_reg <= 1'b0;
          else found_reg <= 1'b0; // Staying in S1 means no completion
        
        2'b10: // Prev state was '1,0'. If input is 1, we complete the sequence.
          if (in == 1'b1) found_reg <= 1'b1;
          else found_reg <= 1'b0;
      endcase
    end
  end

  assign found = found_reg;

endmodule
