module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding: 0->Start, 1->Matched '1', 2->Matched '1,0'
  parameter S_IDLE = 3'd0;
  parameter S_ONE  = 3'd1;
  parameter S_ONE_ZERO = 3'd2;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= S_IDLE;
    else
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
            state <= S_ONE; // Overlapping match for first '1' of next pattern
          else
            state <= S_IDLE;

        S_ONE_ZERO:
          if (in == 1'b1)
            state <= S_IDLE; // Found "1,0,1", reset to start
          else
            state <= S_IDLE;
      endcase
  end

  assign found = (state == S_ONE_ZERO && in == 1'b1);

endmodule
