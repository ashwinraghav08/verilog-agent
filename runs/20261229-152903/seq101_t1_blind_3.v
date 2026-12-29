module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding: 3 bits are sufficient for the sequence "101"
  // S0: Idle (start)
  // S1: Matched '1'
  // S2: Matched '10'
  // S3: Matched '101' (found) - we transition back to S1 or S2 depending on next bit to allow overlap

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= 3'b000;
    else
      case (state)
        3'b000: // Idle, expecting '1'
          if (in == 1'b1)
            state <= 3'b001;
          else
            state <= 3'b000;

        3'b001: // Matched first '1', expecting '0'
          if (in == 1'b0)
            state <= 3'b010;
          else if (in == 1'b1)
            state <= 3'b001; // Overlap: second '1' can be start of new sequence
          else
            state <= 3'b001;

        3'b010: // Matched '10', expecting '1'
          if (in == 1'b1)
            state <= 3'b001; // Found "101", next bit is '1', which starts a new potential sequence
          else
            state <= 3'b000;

        3'b000, 3'b001, 3'b010:
          state <= 3'b000; // Default for safety
      endcase
  end

  assign found = (state == 3'b001) && (/* We need a specific state to indicate the moment we just completed 101 */);

  // Re-evaluating logic: The requirement says "Right after each rising edge... found is 1 if the last three... were 1,0,1".
  // Using a finite state machine where states represent progress makes it hard to output 'found' as a pulse unless we use a specific "found" state or logic.
  // Let's refine the FSM to have a dedicated state for the match or use combinational logic on the current state transitions.

  reg [2:0] next_state;
  reg [2:0] current_state;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      current_state <= 3'b000;
    else
      current_state <= next_state;
  end

  always @(*) begin
    next_state = current_state;
    case (current_state)
      3'b000: // Idle
        if (in == 1'b1)
          next_state = 3'b001;
        else
          next_state = 3'b000;

      3'b001: // Seen '1'
        if (in == 1'b0)
          next_state = 3'b010;
        else if (in == 1'b1)
          next_state = 3'b001; // Overlap case: 1,1 -> second 1 is start of new seq
        else
          next_state = 3'b001;

      3'b010: // Seen '10'
        if (in == 1'b1)
          next_state = 3'b001; // Sequence complete, next state becomes '1' state for overlap
        else
          next_state = 3'b000;

      default:
        next_state = 3'b000;
    endcase
  end

  // Logic to detect the completion of "101"
  // We are in state 3'b010 (saw 1, then 0) and current input is 1.
  // In the sequential block above, if we are in 3'b010 and in==1, next_state becomes 3'b001.
  // To detect the match synchronously right after the edge, we can check:
  // If previous state was 3'b010 AND current input is 1.
  
  assign found = (current_state == 3'b010) && in;

endmodule
