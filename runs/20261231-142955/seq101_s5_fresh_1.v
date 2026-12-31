module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;
  parameter S_IDLE = 3'd0;
  parameter S_SEEN_1 = 3'd1;
  parameter S_SEEN_10 = 3'd2;
  parameter S_MATCH = 3'd3; // Actually represents the state after seeing "101"

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= S_IDLE;
    else
      case (state)
        S_IDLE: 
          if (in == 1'b1)
            state <= S_SEEN_1;
          else
            state <= S_IDLE;

        S_SEEN_1: 
          if (in == 1'b0)
            state <= S_SEEN_10;
          else if (in == 1'b1)
            state <= S_SEEN_1; // Overlapping "1" starts again
          else
            state <= S_IDLE;

        S_SEEN_10: 
          if (in == 1'b1)
            state <= S_MATCH;
          else
            state <= S_IDLE;

        default:
          state <= S_IDLE;
      endcase
  end

  assign found = (state == S_MATCH);

endmodule
