module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;
  // State encoding:
  // 2'b00: S0 - Start/Idle (no match yet)
  // 2'b01: S1 - Matched '1'
  // 2'b10: S2 - Matched '1,0'
  // 2'b11: S3 - Matched '1,0,1' (Found)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= 2'b00;
    else begin
      case (state)
        2'b00: // S0
          if (in == 1'b1)
            state <= 2'b01;
          else
            state <= 2'b00;
        
        2'b01: // S1 (saw '1')
          if (in == 1'b0)
            state <= 2'b10;
          else if (in == 1'b1)
            state <= 2'b01; // Overlap on second '1'
          else
            state <= 2'b00;
        
        2'b10: // S2 (saw '1,0')
          if (in == 1'b1)
            state <= 2'b11; // Complete match
          else if (in == 1'b0)
            state <= 2'b00;
          else
            state <= 2'b00;
        
        2'b11: // S3 (saw '1,0,1') - Found state
          if (in == 1'b1)
            state <= 2'b01; // Overlap: last '1' becomes start of new pattern
          else
            state <= 2'b00;
        
        default:
          state <= 2'b00;
      endcase
    end
  end

  assign found = (state == 2'b11);

endmodule
