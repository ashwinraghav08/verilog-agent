module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding:
  // 3'b000 = S0 (start, no bits matched)
  // 3'b001 = S1 (matched '1')
  // 3'b010 = S2 (matched '10')
  // 3'b011 = S3 (matched '101') -> found = 1

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 3'd0;
      found <= 1'b0;
    end else begin
      case (state)
        3'd0: begin
          if (in == 1'b1)
            state <= 3'd1;
          else
            state <= 3'd0;
        end
        3'd1: begin
          if (in == 1'b0)
            state <= 3'd2;
          else
            state <= 3'd1; // Overlap on '1'
        end
        3'd2: begin
          if (in == 1'b1)
            state <= 3'd3;
          else
            state <= 3'd0;
        end
        3'd3: begin
          found <= 1'b1;
          // After matching '101', the last bit is '1'.
          // If next input is '0', we go to state S2 (matched '10').
          // If next input is '1', we stay in state S1 or reset? 
          // Pattern: 1,0,1. Last bit was 1. 
          // If new in=0 -> sequence becomes 0,1,0... wait.
          // Current history ends with ...1 (the last 1 of 101).
          // New input '0' makes history ...1,0 -> State S2.
          // New input '1' makes history ...1,1 -> No match for prefix '1'? 
          // Actually, if we just saw '1' (end of 101), and see '1',
          // the new sequence starts with this '1'. So go to S1.
          if (in == 1'b0)
            state <= 3'd2;
          else
            state <= 3'd1;
        end
        default: state <= 3'd0;
      endcase
    end
  end

endmodule
