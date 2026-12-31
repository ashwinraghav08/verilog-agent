module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;
  
  // State encoding for sequence detection "1, 0, 1"
  parameter S_IDLE = 3'd0;   // Expecting '1'
  parameter S_FIRST = 3'd1;  // Matched '1', expecting '0'
  parameter S_MATCHED = 3'd2; // Matched '1','0','1' (found), expecting next '1'

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= S_IDLE;
    else begin
      case (state)
        S_IDLE: 
          if (in == 1'b1)
            state <= S_FIRST;
          else
            state <= S_IDLE;

        S_FIRST:
          if (in == 1'b0)
            state <= S_MATCHED; // Completed "1,0", waiting for final '1'
          else if (in == 1'b1)
            state <= S_FIRST;  // Overlap: previous '1' failed because next was '1', but this new bit starts a new potential sequence
          else
            state <= S_IDLE;

        S_MATCHED:
          if (in == 1'b1)
            state <= S_FIRST;  // Overlapping match detected immediately
          else
            state <= S_IDLE;   // Sequence broken, reset to start
      endcase
    end
  end

  assign found = (state == S_MATCHED);

endmodule
