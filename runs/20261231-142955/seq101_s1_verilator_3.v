module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state; // 0: Idle/Start, 1: Seen '1', 2: Seen '10'
  reg found_int;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 3'd0;
      found_int <= 1'b0;
    end else begin
      case (state)
        3'd0: begin // Expecting first '1'
          if (in == 1'b1)
            state <= 3'd1;
          found_int <= 1'b0;
        end
        3'd1: begin // Matched '1', expecting '0'
          if (in == 1'b0)
            state <= 3'd2;
          else if (in == 1'b1)
            state <= 3'd1; // Overlap: new '1' starts sequence again
          found_int <= 1'b0;
        end
        3'd2: begin // Matched '10', expecting final '1'
          if (in == 1'b1) begin
            state <= 3'd0;
            found_int <= 1'b1; // Pattern completed
          end else begin
            state <= 3'd0;
            found_int <= 1'b0;
          end
        end
        default: begin
          state <= 3'd0;
          found_int <= 1'b0;
        end
      endcase
    end
  end

  assign found = found_int;

endmodule
