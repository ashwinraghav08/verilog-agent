module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding: 3 bits to represent the progress of matching "101"
  // S0: Start (no match) - default state after reset or mismatch
  // S1: Matched '1'
  // S2: Matched '10'
  // S3: Matched '101' (found a sequence)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= 3'b000; // Reset to S0
    else begin
      case (state)
        3'b000: // S0: Expecting '1'
          if (in == 1'b1)
            state <= 3'b001; // Move to S1
          else
            state <= 3'b000; // Stay in S0

        3'b001: // S1: Matched '1', expecting '0'
          if (in == 1'b0)
            state <= 3'b010; // Move to S2
          else if (in == 1'b1)
            state <= 3'b001; // Stay in S1 (overlapping "1")
          else
            state <= 3'b000; // Mismatch, go to S0

        3'b010: // S2: Matched '10', expecting '1'
          if (in == 1'b1)
            state <= 3'b000; // Move to S3 then immediately back to S0 for next cycle logic? 
                              // Actually, let's handle output and transition carefully.
                              // If we are in S2 and see '1', we complete "101".
                              // We need to set found=1. What is the new state?
                              // The last bit was '1'. So we should be in S1 for potential overlap (e.g., 10101).
            state <= 3'b001; 
          else
            state <= 3'b000;

        3'b011: // This state is not needed if we handle transitions directly, but let's stick to the flow above.
                  // Re-evaluating state machine logic for clarity and correctness.
                  
        default: state <= 3'b000;
      endcase

      // Let's rewrite the logic inside the always block to be cleaner with a dedicated state for "Matched"
    end
  end

  // Revised State Machine Logic
  reg [2:0] sm_state;
  reg found_reg;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      sm_state <= 3'b000;
    else begin
      case (sm_state)
        3'b000: // Idle
          if (in == 1'b1)
            sm_state <= 3'b001; // Saw '1'
          else
            sm_state <= 3'b000;

        3'b001: // Saw '1', need '0'
          if (in == 1'b0)
            sm_state <= 3'b010; // Saw '10'
          else if (in == 1'b1)
            sm_state <= 3'b001; // Saw '11' -> last is '1', stay here
          else
            sm_state <= 3'b000;

        3'b010: // Saw '10', need '1' to complete
          if (in == 1'b1)
            sm_state <= 3'b001; // Completed '101'. Next state is S1 because the last bit was '1' (allows overlap).
          else
            sm_state <= 3'b000;

        default: sm_state <= 3'b000;
      endcase
    end
  end

  // Assign output based on current state and input
  assign found = (sm_state == 3'b010 && in == 1'b1) ? 1'b1 : 1'b0;

endmodule
