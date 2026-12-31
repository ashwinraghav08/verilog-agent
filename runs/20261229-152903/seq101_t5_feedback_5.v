module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding:
  // 3'b000: Start/Reset (no match)
  // 3'b001: Matched '1' (expecting '0')
  // 3'b010: Matched '10' (expecting '1')
  // 3'b011: Matched '101' (Sequence found, last bit was '1')

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= 3'b000;
    else begin
      case (state)
        3'b000: // Expecting '1'
          if (in == 1'b1)
            state <= 3'b001;
          else
            state <= 3'b000;

        3'b001: // Matched '1', expecting '0'
          if (in == 1'b0)
            state <= 3'b010;
          else if (in == 1'b1)
            state <= 3'b001; // Overlap: last bit is '1'
          else
            state <= 3'b000;

        3'b010: // Matched '10', expecting '1'
          if (in == 1'b1)
            state <= 3'b011; // Sequence found, move to "found" state
          else
            state <= 3'b000;

        3'b011: // Matched '101', sequence found. Last bit was '1'.
                 // Next cycle logic handles transition based on next input.
                 if (in == 1'b1)
                   state <= 3'b001; // Overlap: last bit is '1'
                 else if (in == 1'b0)
                   state <= 3'b000; // Sequence broken, reset to start
          else
            state <= 3'b000;
      endcase
    end
  end

  assign found = (state == 3'b011);

endmodule
