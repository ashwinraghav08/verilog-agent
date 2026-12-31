module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;
  parameter S_IDLE = 3'd0;
  parameter S_SEEN_1 = 3'd1;
  parameter S_SEEN_10 = 3'd2;
  parameter S_MATCH = 3'd3;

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
          else if (in == 1'b1)
            state <= S_SEEN_1; // Overlapping match: "11" keeps the last '1'
          else
            state <= S_IDLE;

        S_SEEN_10: 
          if (in == 1'b1)
            state <= S_MATCH;
          else
            state <= S_IDLE;

        S_MATCH:
          // Pattern found. The last bit was '1'.
          // Since the pattern is "101", the next expected sequence starts with this '1'.
          if (in == 1'b0)
            state <= S_SEEN_10; // Wait for '0' then '1' -> effectively shifted to seeing "01" but logic simplifies to:
                                 // Actually, if we see 101 and next is 0, the sequence becomes ...1010. 
                                 // The last two bits are "01"? No, last three are "010". 
                                 // Let's re-evaluate overlap logic carefully.
                                 // Sequence: 1, 0, 1 (Match). Next input x.
                                 // If x=1: ...1,0,1,1. The suffix "01" is not start of pattern. Suffix "1" is start.
                                 // Wait, pattern is 101. 
                                 // Input stream: 1, 0, 1, 0, 1
                                 // t=2 (1,0,1): Match. State should transition to something that expects '1' after seeing '0'?
                                 // No. After 101, if we see 0, we have 1010. The last two are 10. We need a leading 1. So we go back to S_IDLE? 
                                 // Let's trace: 
                                 // ... 1 (S_SEEN_1)
                                 // ... 1,0 (S_SEEN_10)
                                 // ... 1,0,1 (S_MATCH) -> Found=1.
                                 // Next input 0: Stream is ...,1,0,1,0. Last three: 0,1,0. Not a match. 
                                 //   What is the longest prefix of "101" that is a suffix of "010"? None. So go to S_IDLE? 
                                 //   Actually, suffix "0" doesn't start with 1. Suffix "" doesn't count as progress for '1'.
                                 //   So if next is 0, we reset to S_IDLE? 
                                 //   Let's check the prompt example: "1, 0, 1, 0, 1 has two matches".
                                 //   Indices: 0,1,2 -> 101 (Match 1). Index 3 is 0. Stream so far: 1,0,1,0. Last 3: 0,1,0. No match.
                                 //   Index 4 is 1. Stream so far: 1,0,1,0,1. Last 3: 1,0,1 (Match 2).
                                 //   Transition from S_MATCH (state after 101) on input 0:
                                 //     We have seen "101". New bit is '0'. History ends in "...0". 
                                 //     Does this contain a prefix of "101"? No. So state becomes S_IDLE? 
                                 //     Wait, if next is 1: ...1011. Last 3: 0,1,1. No match. Ends in "1", which is prefix length 1.
                                 //     So on '1', we go to S_SEEN_1. On '0', we go to S_IDLE.
          if (in == 1'b1)
            state <= S_SEEN_1; // Sequence was 101, add 1 -> ...1011. Suffix "1" matches prefix "1".
          else
            state <= S_IDLE;   // Sequence was 101, add 0 -> ...1010. No suffix matches prefix "1".

        default:
          state <= S_IDLE;
      endcase
  end

  assign found = (state == S_MATCH);

endmodule
