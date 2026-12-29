module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding:
  // S0: Idle (no bits matched)
  // S1: Matched '1'
  // S2: Matched '1, 0'
  // S3: Matched '1, 0, 1' (Found!)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= 3'd0;
    else begin
      case (state)
        3'd0: // Idle
          if (in == 1'b1)
            state <= 3'd1;
          else
            state <= 3'd0;

        3'd1: // Matched '1'
          if (in == 1'b0)
            state <= 3'd2;
          else if (in == 1'b1)
            state <= 3'd1; // Overlap on second '1'
          else
            state <= 3'd0;

        3'd2: // Matched '1, 0'
          if (in == 1'b1)
            state <= 3'd3; // Found!
          else if (in == 1'b0)
            state <= 3'd2; // Stay in S2 for '1,0,0' then reset logic handles next
          else
            state <= 3'd0;

        3'd3: // Matched '1, 0, 1' (Found state)
          if (in == 1'b0)
            state <= 3'd2; // Transition to S2 for potential new match starting at this '0'
          else if (in == 1'b1)
            state <= 3'd1; // Overlap: the last '1' becomes the start of a new pattern
          else
            state <= 3'd0;
      endcase
    end
  end

  assign found = (state == 3'd3);

endmodule
