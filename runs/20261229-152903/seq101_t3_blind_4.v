module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding
  // S_IDLE : 000 (waiting for first '1')
  // S_ONE  : 001 (saw '1', waiting for '0')
  // S_ZERO : 010 (saw '1','0', waiting for '1')
  // S_MATCH: 011 (saw '1','0','1' - match detected)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= 3'b000;
    else
      case (state)
        3'b000: // Idle, waiting for '1'
          if (in == 1'b1)
            state <= 3'b001;
          else
            state <= 3'b000;

        3'b001: // Saw '1', waiting for '0'
          if (in == 1'b0)
            state <= 3'b010;
          else if (in == 1'b1)
            state <= 3'b001; // Overlapping match of first two bits (e.g., 1,1...)
          else
            state <= 3'b001;

        3'b010: // Saw '1','0', waiting for '1'
          if (in == 1'b1)
            state <= 3'b011; // Match found
          else if (in == 1'b0)
            state <= 3'b010; // Overlapping match of last two bits (e.g., ...0,0)
          else
            state <= 3'b010;

        3'b011: // Match found (1,0,1)
          if (in == 1'b1)
            state <= 3'b011; // Overlapping match ends with '1', start new pattern immediately
          else if (in == 1'b0)
            state <= 3'b010; // Transition to seeing the '0' of the next potential pattern
          else
            state <= 3'b011;

        default:
          state <= 3'b000;
      endcase
  end

  assign found = (state == 3'b011);

endmodule
