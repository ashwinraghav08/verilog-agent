module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;
  reg found_reg;

  // State encoding
  parameter IDLE = 3'd0;
  parameter GOT_1 = 3'd1;
  parameter GOT_10 = 3'd2;
  parameter GOT_101 = 3'd3;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= IDLE;
    else begin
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
            state <= GOT_1; // Stay on '1' to allow overlapping starts like "11..."

        GOT_10:
          if (in == 1'b1)
            state <= GOT_101;
          else
            state <= IDLE; // Break pattern "100...", reset to start looking for first '1'

        GOT_101:
          found_reg = 1'b1;
          if (in == 1'b0)
            state <= IDLE; // Pattern broken after match, must restart
          else
            state <= GOT_1; // Overlap: last '1' is start of new sequence "1..."

        default:
          state <= IDLE;
      endcase
    end
  end

  assign found = found_reg;

endmodule
