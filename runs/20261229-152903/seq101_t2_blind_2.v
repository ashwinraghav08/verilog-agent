module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding: 
  // S0: Initial/Reset state (no history)
  // S1: Last bit was 1
  // S2: Last two bits were 1, 0
  // S3: Match detected (1, 0, 1) - also acts as transition to S1 for overlapping

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= 3'd0;
    else
      case (state)
        3'd0: 
          if (in == 1'b1)
            state <= 3'd1;
          else
            state <= 3'd0;
          
        3'd1: 
          if (in == 1'b0)
            state <= 3'd2;
          else
            state <= 3'd1;
            
        3'd2: 
          if (in == 1'b1) begin
            state <= 3'd1; // Overlap: the last '1' becomes the start of a new sequence
            found <= 1'b1;
          end
          else
            state <= 3'd0;

        3'd3: 
          if (in == 1'b0)
            state <= 3'd2;
          else
            state <= 3'd1;
            
        default:
          state <= 3'd0;
      endcase
  end
  
  // Note: The problem description implies the detection happens immediately after sampling.
  // However, a standard FSM approach sets 'found' based on the current state transition or state.
  // Based on "Right after each rising edge... found is 1 if the last three sampled bits were 1,0,1":
  // We need to output 1 when we are in state S3 (which represents having seen 1,0,1).
  
  assign found = (state == 3'd1) ? 1'b0 : 
                 (state == 3'd2) ? 1'b0 : 
                 (state == 3'd3) ? 1'b1 : 
                 1'b0;

endmodule
