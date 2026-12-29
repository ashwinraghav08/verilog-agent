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
          found <= 1'b0;

        S_1:
          if (in == 1'b0)
            state <= S_10;
          else
            state <= S_1;
          found <= 1'b0;

        S_10:
          if (in == 1'b1)
            state <= S_101;
          else
            state <= S_IDLE;
          found <= 1'b0;

        S_101:
          if (in == 1'b0)
            state <= S_10; // Overlap: "0,1" is start of "1,0,1"? No. "0,1" is not "1". 
                            // Wait, pattern is 1,0,1. After 1,0,1, if next is 0, we have sequence ...,1,0,1,0.
                            // The last two bits are 1,0. So we transition to state S_10.
            else if (in == 1'b1)
              state <= S_1; // Overlap: ...,1,0,1,1. Last two bits are 0,1? No. Last bit is 1. 
                             // Sequence ends in ...1. So we go to S_1.
            begin
              state <= S_101;
              found <= 1'b1;
            end
          else
            state <= S_IDLE;
          found <= (state == S_101) ? 1'b1 : 1'b0;
      endcase
  end

endmodule
