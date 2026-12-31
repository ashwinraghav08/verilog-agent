module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;
  
  // State encoding: 
  // S_IDLE   : Expecting first '1'
  // S_FIRST  : Matched first '1', expecting '0'
  // S_MATCHED: Matched '1','0','1' (found), reset to S_IDLE for overlapping

  parameter S_IDLE = 3'd0;
  parameter S_FIRST = 3'd1;
  parameter S_MATCHED = 3'd2;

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
            state <= S_MATCHED; // Sequence is 1, 0 -> next bit decides found
          else if (in == 1'b1)
            state <= S_FIRST; // Overlapping: previous "1,0" failed, but we have a new "1"
          else
            state <= S_IDLE;

        S_MATCHED:
          state <= S_IDLE; // Pattern complete, reset to start for overlapping detection
      endcase
    end
  end

  assign found = (state == S_FIRST && in == 1'b1);

endmodule
