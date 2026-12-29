module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding:
  // 0: Start/Reset (expecting 1)
  // 1: Matched '1' (expecting 0)
  // 2: Matched '10' (expecting 1 to complete)
  // 3: Matched '101' (found sequence, last bit was 1, so we stay in state 1 for overlap possibility)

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
            state <= 3'b001; // Overlap: last bit is 1, so we are still in "matched 1" state
          else
            state <= 3'b000;

        3'b010: // Matched '10', expecting '1' to complete
          if (in == 1'b1)
            state <= 3'b001; // Sequence found. The last bit is '1'. 
                              // For the next cycle, we treat this '1' as the start of a new potential sequence.
          else
            state <= 3'b000;

        default: state <= 3'b000;
      endcase
    end
  end

  assign found = (state == 3'b000 && in == 1'b1) ? 1'b0 : // This logic is wrong based on previous attempt. 
                  (state == 3'b001 && in == 1'b0) ? 1'b0 :
                  (state == 3'b010 && in == 1'b1);

endmodule
