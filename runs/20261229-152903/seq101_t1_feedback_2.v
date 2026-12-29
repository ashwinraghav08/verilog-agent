module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;
  reg found_reg;

  // State encoding:
  // 3'd0 = IDLE (waiting for first '1')
  // 3'd1 = GOT_1 (saw '1', waiting for '0')
  // 3'd2 = GOT_10 (saw '1','0', waiting for final '1')
  // 3'd3 = GOT_101 (Match detected)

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
            state <= GOT_1; // Overlap: second '1' stays in GOT_1 state

        GOT_10:
          if (in == 1'b1)
            state <= GOT_101;
          else
            state <= IDLE; // Break in pattern "100..." resets to start

        GOT_101:
          found_reg = 1'b1;
          if (in == 1'b0)
            state <= IDLE; // Pattern broken after match, must restart from scratch
          else
            state <= GOT_1; // Overlap: the last '1' can be the start of a new "101"

        default:
          state <= IDLE;
      endcase
  end

  assign found = found_reg;

endmodule
