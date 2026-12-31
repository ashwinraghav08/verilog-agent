module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

reg [2:0] state; // 000: Idle/Start, 001: Seen '1', 010: Seen '10', 011: Match '101'

always @(posedge clk or negedge rst_n) begin
  if (!rst_n) begin
    state <= 3'b000;
  end else begin
    case (state)
      3'b000: // Idle or start of sequence
        if (in == 1'b1)
          state <= 3'b001;
        else
          state <= 3'b000;
        
      3'b001: // Last bit was '1'
        if (in == 1'b0)
          state <= 3'b010;
        else if (in == 1'b1)
          state <= 3'b001; // Overlap possible (e.g., "11" -> second '1' starts new potential seq)
        else
          state <= 3'b000;

      3'b010: // Last two bits were '10'
        if (in == 1'b1)
          state <= 3'b011; // Match found ('101')
        else if (in == 1'b0)
          state <= 3'b010; // Stay in state for "100" (still waiting for '1' after '0')? No, reset logic needed.
          // Actually: If we have "10" and see '0', sequence broken. Next '1' starts fresh.
          state <= 3'b000; 
        else
          state <= 3'b000;

      3'b011: // Match found ('101')
        found = 1'b1;
        if (in == 1'b0)
          state <= 3'b010; // Next bit '0' continues potential match for next "101" starting at index i+2? 
                             // Wait: Pattern is 1,0,1. After seeing 1,0,1 and getting a new bit:
                             // If new bit is 0: History is ...,1,0,1,0. The last two are 1,0. So we go to state '10'.
        else if (in == 1'b1)
          state <= 3'b001; // History is ...,1,0,1,1. Last bit is 1. We reset to state '1' because the new '1' could be start of new seq.
                             // Specifically: ...1,0,1,1 -> The last three are 0,1,1 (no match). 
                             // But the last one is '1', so we are in state '1'.
        else
          state <= 3'b000;
    endcase
  end
end

assign found = (state == 3'b011) ? 1'b1 : 1'b0;

endmodule
