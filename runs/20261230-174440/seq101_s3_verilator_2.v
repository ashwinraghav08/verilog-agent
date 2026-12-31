module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding based on history of last 3 bits
  // 0: "x" (less than 1 bit seen or pattern reset)
  // 1: "1" (last bit was 1)
  // 2: "1,0" (last two bits were 1,0)
  parameter S_IDLE = 3'd0;
  parameter S_ONE  = 3'd1;
  parameter S_ONE_ZERO = 3'd2;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= S_IDLE;
    else begin
      case (state)
        S_IDLE:
          if (in == 1'b1)
            state <= S_ONE;
          else
            state <= S_IDLE;

        S_ONE:
          if (in == 1'b0)
            state <= S_ONE_ZERO;
          else if (in == 1'b1)
            state <= S_ONE; // Overlapping match: the new '1' becomes the start of a new pattern
          else
            state <= S_IDLE;

        S_ONE_ZERO:
          if (in == 1'b1)
            state <= S_IDLE; // Pattern "1,0,1" detected, reset to idle for next potential match
          else
            state <= S_IDLE;
      endcase
    end
  end

  // The pattern is detected exactly when we transition into the state representing "1,0,1"
  // Since our states track history up to length 2, detecting the final '1' requires checking the state before this edge.
  // Logic: If we are in S_ONE_ZERO (history was 1,0) and current input is 1, then the sequence is 1,0,1.
  assign found = (state == S_ONE_ZERO && in == 1'b1);

endmodule
