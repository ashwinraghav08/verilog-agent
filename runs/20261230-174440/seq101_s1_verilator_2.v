module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding:
  // 3'd0: Idle / Start
  // 3'd1: Seen '1' (match of first bit)
  // 3'd2: Seen '1', '0' (match of first two bits)
  // 3'd3: Matched '1', '0', '1'

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 3'd0;
    end else begin
      case (state)
        3'd0: 
          if (in == 1'b1)
            state <= 3'd1;
          else
            state <= 3'd0;
        
        3'd1: 
          if (in == 1'b0)
            state <= 3'd2;
          else if (in == 1'b1)
            state <= 3'd1; // Overlapping potential start
        
        3'd2: 
          if (in == 1'b1)
            state <= 3'd3;
          else if (in == 1'b0)
            state <= 3'd0; // Pattern broken, restart from scratch
        
        3'd3: 
          found = 1'b1;
          if (in == 1'b1)
            state <= 3'd1; // Last bit is '1', could start new pattern
          else
            state <= 3'd0;
        
        default:
          state <= 3'd0;
      endcase
    end
  end

  assign found = (state == 3'd3);

endmodule
