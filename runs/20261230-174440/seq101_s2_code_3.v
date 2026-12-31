module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

// State encoding:
// S_IDLE : No match progress (or sequence broken). Represents history ending in something that isn't a valid start of "101" except we track specifically what we've seen.
// Actually, simpler FSM approach:
// STATE_IDLE: Last bit was not '1' (or reset). Next input '1' moves to S_SEEN_1.
// STATE_SEEN_1: Last bit was '1'. Next input '0' moves to S_SEEN_10.
//             Next input '1': Sequence is "1,1". The last bit is '1', which can start a new sequence. Stay in S_SEEN_1.
// STATE_SEEN_10: Last bits were "1,0". 
//               If next is '1': Match found ("1,0,1"). The new last bit is '1'. Since the pattern starts with '1', this new '1' can start a new sequence. Transition to S_SEEN_1.
//               If next is '0': Sequence "1,0,0". Last bit '0'. Cannot start sequence. Go to STATE_IDLE.

reg [2:0] current_state;

parameter IDLE = 3'd0;
parameter SEEN_1 = 3'd1;
parameter SEEN_10 = 3'd2;

always @(posedge clk or negedge rst_n) begin
  if (!rst_n)
    current_state <= IDLE;
  else
    case (current_state)
      IDLE: 
        if (in == 1'b1)
          current_state <= SEEN_1;
        else
          current_state <= IDLE;

      SEEN_1:
        if (in == 1'b0)
          current_state <= SEEN_10;
        else if (in == 1'b1)
          current_state <= SEEN_1; // Overlap: "11" -> last is "1", potential start of new seq
        else 
          current_state <= IDLE;

      SEEN_10:
        if (in == 1'b1)
          current_state <= SEEN_1; // Match found, new last bit is '1', start new potential match
        else if (in == 1'b0)
          current_state <= IDLE;   // "100" -> broken, reset
        else 
          current_state <= IDLE;
    endcase
end

assign found = (current_state == SEEN_10 && in == 1'b1);

endmodule
