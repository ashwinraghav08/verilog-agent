module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding:
  // 3'd0: Idle or Reset. History suffix does not match prefix of "101".
  // 3'd1: Last bit was '1'. History suffix matches first char of "101".
  // 3'd2: Last two bits were '1', '0'. History suffix matches first two chars of "101".
  // 3'd3: Found match. We can reuse states to detect overlapping patterns without a separate "found" state.

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 3'd0;
    end else begin
      case (state)
        3'd0: // Idle
          if (in == 1'b1)
            state <= 3'd1;
          else
            state <= 3'd0;

        3'd1: // Last bit was '1'
          if (in == 1'b0)
            state <= 3'd2;
          else if (in == 1'b1)
            state <= 3'd1; // Overlap: "11", last is '1'
          else
            state <= 3'd0;

        3'd2: // Last two bits were '1', '0'
          if (in == 1'b1)
            state <= 3'd3; // Found match "101"
          else if (in == 1'b0)
            state <= 3'd2; // Overlap check: Sequence "...1010". Last two are "10"? 
                            // Wait. Previous state was 2, meaning history ended in "10".
                            // New input is '0'. History ends in "100".
                            // Does "100" end in a prefix of "101"? No.
                            // But let's re-evaluate the overlap logic for "10101".
                            // 1 -> state 1.
                            // 0 -> state 2 ("10").
                            // 1 -> state 3 (Found). Output found=1.
                            // Next input '0'. Stream: ...1010. Last bit is '0'.
                            // History suffix: "10". This matches prefix of "101" (length 2).
                            // So next state should be 2.
                            // Logic: If current input is '0', and we came from state 3?
                            // Actually, if we are in state 2 (history ends in 1,0) and get '0',
                            // the new history ends in 0. The suffix before that was 1.
                            // So we have "...10". This is state 2 again? No.
                            // Let's trace carefully:
                            // State 2 implies last bit=0, second last=1.
                            // Input '0': Last becomes 0. Second last becomes old_last (which was 0).
                            // New suffix: "00". Does not match prefix "1". Go to state 0.
                            else begin
            state <= 3'd0;
          end

        3'd3: // Just found match (History ends in ...101)
          if (in == 1'b1)
            state <= 3'd1; // Overlap: "...1011". Last is '1'. Matches prefix "1".
          else if (in == 1'b0)
            state <= 3'd2; // Overlap: "...1010". Last two are "10". Matches prefix "10".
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
