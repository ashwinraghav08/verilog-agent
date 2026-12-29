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
  parameter S_MATCH= 3'd3;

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
          else if (in == 1'b1)
            state <= S_1;
          else
            state <= S_IDLE;
        S_10:
          if (in == 1'b1)
            state <= S_MATCH;
          else
            state <= S_IDLE;
        S_MATCH:
          if (in == 1'b1)
            state <= S_1; // Overlap: the last '1' is the start of a new pattern
          else
            state <= S_IDLE;
        default:
          state <= S_IDLE;
      endcase
  end

  assign found = (state == S_MATCH);

endmodule
