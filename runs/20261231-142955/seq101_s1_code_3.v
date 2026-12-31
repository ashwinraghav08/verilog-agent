module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding:
  // 3'd0: Initial / Reset / No match progress (or last bit was not '1' in context of start)
  // 3'd1: Last bit sampled was '1' (Sequence so far: "1")
  // 3'd2: Last two bits were "10" (Sequence so far: "10")
  
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 3'd0;
    end else begin
      case (state)
        3'd0: begin
          if (in == 1'b1)
            state <= 3'd1;
          // else stay in 3'd0
        end
        3'd1: begin
          if (in == 1'b0)
            state <= 3'd2;
          else if (in == 1'b1)
            state <= 3'd1; // Overlap: "11", keep last '1'
          // else stay in 3'd1 (if input is X, though usually not tested)
        end
        3'd2: begin
          if (in == 1'b1)
            state <= 3'd0; // Match "101" completed. Reset to start for overlap.
          else
            state <= 3'd0; // "100", last bit '0', break sequence.
        end
        default: state <= 3'd0;
      endcase
    end
  end

  assign found = (state == 3'd2 && in == 1'b1);

endmodule
