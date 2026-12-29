module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding: 000=Idle, 001=Got_1, 010=Got_10, 011=Got_101 (Found)
  parameter IDLE = 3'd0;
  parameter GOT_1 = 3'd1;
  parameter GOT_10 = 3'd2;
  parameter GOT_101 = 3'd3;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= IDLE;
    else
      case (state)
        IDLE:
          if (in == 1'b1)
            state <= GOT_1;
          else
            state <= IDLE;

        GOT_1:
          if (in == 1'b0)
            state <= GOT_10;
          else
            state <= GOT_1; // Overlap on second '1' of potential "11..." doesn't reset to idle, stays at GOT_1

        GOT_10:
          if (in == 1'b1)
            state <= GOT_101;
          else
            state <= IDLE; // Break in pattern "100..." resets to start looking for first '1'

        GOT_101:
          found = 1'b1;
          if (in == 1'b0)
            state <= IDLE; // Pattern broken after match, must restart from scratch
          else
            state <= GOT_1; // Overlap: the last '1' can be the start of a new "101"

        default:
          state <= IDLE;
      endcase
  end

endmodule
