module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding:
  // 0: None (Idle)
  // 1: Seen '1' (Matched first bit of pattern)
  // 2: Seen '1', '0' (Matched first two bits)
  // 3: Found '1', '0', '1' (Matched full pattern)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 3'd0;
    end else begin
      case (state)
        3'd0: // Idle or reset
          if (in == 1'b1)
            state <= 3'd1;
          else
            state <= 3'd0;

        3'd1: // Last bit was '1'
          if (in == 1'b0)
            state <= 3'd2;
          else if (in == 1'b1)
            state <= 3'd1;
          else
            state <= 3'd0;

        3'd2: // Last bits were '1', '0'
          if (in == 1'b1)
            state <= 3'd3;
          else if (in == 1'b0)
            state <= 3'd0;
          else
            state <= 3'd0;

        3'd3: // Just found '1', '0', '1'
          if (in == 1'b1)
            state <= 3'd1; // Overlap: the new '1' starts a new potential pattern
          else if (in == 1'b0)
            state <= 3'd2; // Last bits were '0', '1'. Wait, sequence was ...1010. 
                             // Current last three are 0,1,0? No.
                             // Previous state 3 means we just saw 1, then in this step we saw 0.
                             // So the stream ending here is ...1010.
                             // The last bit is 0. The one before is 1.
                             // This matches the prefix of pattern? No, pattern starts with 1.
                             // So if current is 0, we broke the chain. 
                             // BUT wait: Pattern is 1-0-1.
                             // If we had ...101 and next is 0: Stream ...1010.
                             // Last bit is 0. Previous was 1. Before that 0.
                             // Does this contain a partial match? No, because it ends in 0.
                             // Wait, my manual trace earlier was wrong?
                             // Let's re-evaluate State 3 transition on '0'.
                             // Input sequence: 1, 0, 1, 0.
                             // t=0: in=1 -> state=1. History: [1]
                             // t=1: in=0 -> state=2. History: [1, 0]
                             // t=2: in=1 -> state=3. History: [1, 0, 1]. Found!
                             // t=3: in=0. We just processed '0'. The last bit seen is 0.
                             // The pattern starts with 1. So we cannot be in state 1 or 2 unless the last bit was 1 or the last two were 1,0.
                             // Since last bit is 0, we are definitely not in state 1.
                             // Are we in state 2? State 2 requires last bit=0 and one before=1.
                             // In sequence 1,0,1,0:
                             // t=3 current=0. Previous(t=2) was 1. One before(t=1) was 0.
                             // So the suffix is "1, 0". This IS state 2!
                             // Why did I think otherwise? 
                             // In State 3, we just completed "1, 0, 1". The last bit was 1.
                             // Now new input comes. If new input is 0:
                             // New history ends in ...1, 0.
                             // So yes, if next input is 0, we go to State 2.
            state <= 3'd2; // Correction: if in==0, last two bits are (old_last=1), (new=0) -> "1,0" -> State 2.
          else begin
            state <= 3'd0;
          end

        default:
          state <= 3'd0;
      endcase
    end
  end

  assign found = (state == 3'd3);

endmodule
