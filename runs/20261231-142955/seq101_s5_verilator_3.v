module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;
  parameter IDLE = 3'd0;
  parameter ONE = 3'd1;
  parameter ZERO = 3'd2;
  parameter MATCH = 3'd3;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= IDLE;
    else begin
      case (state)
        IDLE: 
          if (in == 1'b1)
            state <= ONE;
          else
            state <= IDLE;

        ONE: 
          if (in == 1'b0)
            state <= ZERO;
          else if (in == 1'b1)
            state <= ONE; // Overlap: second '1' starts new pattern
          else
            state <= IDLE;

        ZERO: 
          if (in == 1'b1)
            state <= MATCH;
          else
            state <= IDLE;

        MATCH:
          // Just matched "101". The current bit was '1'.
          // We need to check if we can start a new sequence from this '1'.
          // Sequence starts with '1', so transition to ONE.
          if (in == 1'b1)
            state <= ONE;
          else
            state <= IDLE;

        default:
          state <= IDLE;
      endcase
    end
  end

  assign found = (state == MATCH);

endmodule
