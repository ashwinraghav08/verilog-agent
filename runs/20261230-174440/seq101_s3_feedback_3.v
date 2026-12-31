module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding representing the length of the matched prefix of "1,0,1"
  // S_IDLE : 0 - No match started or broken (e.g., saw '0' or start)
  // S_ONE  : 1 - Matched "1"
  // S_TWO  : 2 - Matched "1,0"

  parameter S_IDLE = 3'd0;
  parameter S_ONE  = 3'd1;
  parameter S_TWO  = 3'd2;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= S_IDLE;
    else begin
      case (state)
        S_IDLE:
          if (in)
            state <= S_ONE;
          else
            state <= S_IDLE;

        S_ONE:
          if (in)
            state <= S_ONE; // Overlapping: 1,1 -> last bit is '1', still matches prefix "1"
          else
            state <= S_TWO; // Sequence 1,0

        S_TWO:
          if (in) begin
            // Match found (sequence was 1,0,1)
            // Output found will be set by the logic below.
            // New state: The last bit is '1'. This can start a new sequence "1".
            // So we transition to S_ONE to capture the potential for another match starting here.
            state <= S_ONE; 
          end else
            state <= S_IDLE; // Sequence 1,0,0 -> broken
      endcase
    end
  end

  assign found = ((state == S_TWO) && (in));

endmodule
