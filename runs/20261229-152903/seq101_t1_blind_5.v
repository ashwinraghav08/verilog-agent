module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding:
  // S0: Start / Expecting '1'
  // S1: Saw '1', Expecting '0'
  // S2: Saw '1','0', Expecting '1' (Match detected here)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= 3'd0;
    else
      case (state)
        3'd0: // Start
          if (in == 1'b1)
            state <= 3'd1;
          else
            state <= 3'd0;

        3'd1: // Saw '1', need '0'
          if (in == 1'b0)
            state <= 3'd2;
          else
            state <= 3'd1;

        3'd2: // Saw '1','0', need '1' to complete pattern
          if (in == 1'b1) begin
            state <= 3'd2; // Overlapping match: keep in state for next potential match
            found    <= 1'b1;
          end else begin
            state <= 3'd0; // Pattern broken, reset to start
            found    <= 1'b0;
          end

        default:
          state <= 3'd0;
      endcase
  end

endmodule
