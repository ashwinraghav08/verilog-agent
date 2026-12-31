module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;
  // State encoding:
  // 3'd0: Start / Reset / Last bit was not '1' (or start of sequence)
  // 3'd1: Last bit was '1' (sequence so far: "1")
  // 3'd2: Last two bits were "10" (sequence so far: "10")

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 3'd0;
    end else begin
      case (state)
        3'd0: begin
          if (in == 1'b1)
            state <= 3'd1;
          // else remains 3'd0
        end
        3'd1: begin
          if (in == 1'b0)
            state <= 3'd2;
          else if (in == 1'b1)
            state <= 3'd1; // Overlap handled: "11" -> last bit is '1'
          // else remains 3'd1 (if in==X, though usually not tested in simple logic)
        end
        3'd2: begin
          if (in == 1'b1)
            state <= 3'd0; // Match complete "101", reset to start for overlap potential
          else
            state <= 3'd0; // "100" -> last bit '0', not part of new sequence starting with '1'
        end
        default: state <= 3'd0;
      endcase
    end
  end

  // Output logic: found is 1 only when we complete the pattern (transition to state 0 from state 2 on a '1')
  // Since we update state in the same clock edge, we need a separate register or logic to capture the completion.
  // The requirement says "Right after each rising edge... found is 1 if the last three... were 1,0,1".
  // This implies found should be 1 during the cycle where the match is confirmed.
  
  reg found_int;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      found_int <= 1'b0;
    end else begin
      case (state)
        3'd0: 
          if (in == 1'b1) begin
            state <= 3'd1;
            found_int <= 1'b0; // Sequence "1" is not complete
          end else begin
            state <= 3'd0;
            found_int <= 1'b0;
          end
        3'd1: 
          if (in == 1'b0) begin
            state <= 3'd2;
            found_int <= 1'b0; // Sequence "10" is not complete
          end else if (in == 1'b1) begin
            state <= 3'd1; // Overlap: "11", last bit '1'
            found_int <= 1'b0;
          end else begin
            state <= 3'd1;
            found_int <= 1'b0;
          end
        3'd2: 
          if (in == 1'b1) begin
            state <= 3'd0; // Match "101" completed. Reset to start.
            found_int <= 1'b1; // Pattern found!
          end else begin
            state <= 3'd0;
            found_int <= 1'b0;
          end
        default: 
          state <= 3'd0;
          found_int <= 1'b0;
      endcase
    end
  end

  assign found = found_int;

endmodule
