module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding:
  // S0 = 000 (start, expecting '1')
  // S1 = 001 (saw '1', expecting '0')
  // S2 = 010 (saw '1','0', expecting '1') -> Match found here
  // S3 = 011 (error recovery after mismatch in sequence)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= 3'd0;
    else
      case (state)
        3'd0: begin // Expecting '1'
          if (in == 1'b1)
            state <= 3'd1;
          else
            state <= 3'd0;
        end

        3'd1: begin // Saw '1', expecting '0'
          if (in == 1'b0)
            state <= 3'd2;
          else
            state <= 3'd1; // Still have the first '1'
        end

        3'd2: begin // Saw '1','0', expecting '1' for match
          if (in == 1'b1)
            state <= 3'd0; // Match found, reset to start (overlapping allowed)
          else
            state <= 3'd3; // Mismatch, need to restart search
        end

        3'd3: begin // Resetting after mismatch
          if (in == 1'b1)
            state <= 3'd1;
          else
            state <= 3'd0;
        end
      endcase
  end

  assign found = (state == 3'd2);

endmodule
