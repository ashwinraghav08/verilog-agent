module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;
  parameter S_IDLE = 3'd0;
  parameter S_1    = 3'd1;
  parameter S_10   = 3'd2;
  parameter S_101  = 3'd3;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= S_IDLE;
    else
      case (state)
        S_IDLE:
          if (in == 1'b1)
            state <= S_1;
          else
            state <= S_IDLE;
        S_1:
          if (in == 1'b0)
            state <= S_10;
          else
            state <= S_1;
        S_10:
          if (in == 1'b1)
            state <= S_101;
          else
            state <= S_IDLE;
        S_101:
          if (in == 1'b0)
            state <= S_10; // Overlap: the '0' starts a new potential sequence
          else
            state <= S_1; // Overlap: the '1' could start a new sequence
      endcase
  end

  assign found = (state == S_101) ? 1'b1 : 1'b0;

endmodule
