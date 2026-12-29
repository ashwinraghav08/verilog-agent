module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;
  reg found_reg;
  
  parameter S_IDLE = 3'd0; // Expecting '1'
  parameter S_1    = 3'd1; // Saw '1', expecting '0'
  parameter S_10   = 3'd2; // Saw '1,0', expecting '1'
  parameter S_101  = 3'd3; // Saw '1,0,1' (Match!)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= S_IDLE;
    else begin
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
            state <= S_1; // Overlap on '1'

        S_10:
          if (in == 1'b1)
            state <= S_101;
          else
            state <= S_IDLE; // Sequence broken, reset to start

        S_101:
          found_reg = 1'b1;
          if (in == 1'b1)
            state <= S_1; // Overlap: the last '1' is the start of next '101'
          else
            state <= S_10; // Sequence broken, keep '0' as partial match for next '1'
      endcase
    end
  end

  assign found = found_reg;

endmodule
