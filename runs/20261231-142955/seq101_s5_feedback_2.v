module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;
  parameter S_IDLE = 3'd0;
  parameter S_SEEN_1 = 3'd1;
  parameter S_MATCH = 3'd2;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= S_IDLE;
    else begin
      case (state)
        S_IDLE: 
          if (in == 1'b1)
            state <= S_SEEN_1;
          else
            state <= S_IDLE;

        S_SEEN_1: 
          if (in == 1'b0)
            state <= S_MATCH;
          else if (in == 1'b1)
            state <= S_SEEN_1; // Overlapping match possible
          else
            state <= S_IDLE;

        S_MATCH: 
          if (in == 1'b1)
            state <= S_SEEN_1; // "1011" -> last two are "01", reset to S_SEEN_1 for potential new start? 
            // Wait, pattern is 101. 
            // Current: ...101 (Match). Next bit '1'. Sequence ends ...1011. Last 3 are 011 (No match).
            // But if sequence is ...10101 (Overlapping), after first 101, we have seen "1". 
            // Let's trace: 
            // State S_MATCH means we just saw '1' after '10'. So current history ends in "101".
            // If next input is '1', history becomes "...1011". Last 3 are "011" != "101".
            // However, the suffix of "1011" that matches a prefix of "101" is "1" (the last bit).
            // So we should go to S_SEEN_1.
            if (in == 1'b0) begin
              state <= S_IDLE;
            end else begin
              state <= S_SEEN_1;
            end
          else if (in == 1'b1)
            state <= S_SEEN_1;

        default:
          state <= S_IDLE;
      endcase
    end
  end

  assign found = (state == S_MATCH);

endmodule
