module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding:
  // S_IDLE: History is effectively empty or doesn't match start of "101" (e.g., just saw 0)
  // S_ONE : Last bit was '1' (History: "1")
  // S_ONE_ZERO: Last two bits were '1', then '0' (History: "1,0")
  parameter S_IDLE = 3'd0;
  parameter S_ONE = 3'd1;
  parameter S_ONE_ZERO = 3'd2;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= S_IDLE;
    else begin
      case (state)
        S_IDLE:
          if (in == 1'b1)
            state <= S_ONE;
          else
            state <= S_IDLE;

        S_ONE:
          if (in == 1'b0)
            state <= S_ONE_ZERO;
          else if (in == 1'b1)
            state <= S_ONE; // Overlap: "1,1" -> new last is '1'
          else
            state <= S_IDLE;

        S_ONE_ZERO:
          if (in == 1'b1)
            state <= S_IDLE; // Pattern complete ("1,0,1"), reset to start looking for new pattern
          else
            state <= S_IDLE;
      endcase
    end
  end

  // The sequence is detected when the input completes the "1,0" history with a '1'.
  // At this specific clock edge:
  // - state holds S_ONE_ZERO (meaning previous bits were 1, 0)
  // - in is currently 1
  assign found = (state == S_ONE_ZERO && in == 1'b1);

endmodule
