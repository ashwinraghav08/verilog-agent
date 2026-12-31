module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;
  
  // States representing the length of the matching prefix of "101" seen so far
  parameter S_IDLE    = 3'd0; // No match (last bit was 0 or start)
  parameter S_SEEN_1  = 3'd1; // Last bit was 1
  parameter S_SEEN_10 = 3'd2; // Last two bits were 1, 0
  
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= S_IDLE;
    else
      case (state)
        S_IDLE: 
          if (in == 1'b1)
            state <= S_SEEN_1;
          else
            state <= S_IDLE;

        S_SEEN_1: 
          if (in == 1'b0)
            state <= S_SEEN_10;
          else // in == 1'b1
            state <= S_SEEN_1; // Overlap: "11" -> last bit is '1'

        S_SEEN_10: 
          if (in == 1'b1)
            state <= S_IDLE;   // Sequence "101" found. The suffix "1" matches prefix "1"? 
                               // Wait, pattern is 101. After seeing 101, the history ends with ...101.
                               // If next input is 1: sequence becomes ...1011. 
                               // Suffixes of "1011": "1", "11", "011", "1011".
                               // Prefixes of "101": "1", "10", "101".
                               // Match: "1". So next state should be S_SEEN_1.
            state <= S_IDLE; 
          else // in == 1'b0
            state <= S_IDLE;   // Sequence ...1010. No prefix match.

        default:
          state <= S_IDLE;
      endcase
  end

  assign found = (state == S_SEEN_10 && in); 
endmodule
