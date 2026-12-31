module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding:
  // 3'd0: No partial match (or start of sequence)
  // 3'd1: Last bit was '1' (Potential start of pattern)
  // 3'd2: Last two bits were '1', '0'
  // 3'd3: Last three bits were '1', '0', '1' (Match found)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 3'd0;
    end else begin
      case (state)
        3'd0: 
          if (in == 1'b1)
            state <= 3'd1;
          else
            state <= 3'd0;

        3'd1: // Previously saw '1'
          if (in == 1'b0)
            state <= 3'd2; // Seen '1', then '0'
          else if (in == 1'b1)
            state <= 3'd1; // Seen '1', then '1'. Last bit is '1', so potential start.
          else
            state <= 3'd0;

        3'd2: // Previously saw '1', '0'
          if (in == 1'b1)
            state <= 3'd3; // Matched '1', '0', '1'
          else if (in == 1'b0)
            state <= 3'd0; // Seen '1', '0', '0'. Last bit is '0', no start possible.
          else
            state <= 3'd0;

        3'd3: // Matched '1', '0', '1'
          if (in == 1'b1)
            state <= 3'd1; // Overlap: last bit is '1', which is the start of a new pattern.
                             // Sequence so far: ...1011. The suffix '1' matches prefix of '101'.
          else if (in == 1'b0)
            state <= 3'd2; // Sequence so far: ...1010. The suffix '1', '0' matches prefix of '101'.
          else
            state <= 3'd0;

        default:
          state <= 3'd0;
      endcase
    end
  end

  assign found = (state == 3'd3);

endmodule
