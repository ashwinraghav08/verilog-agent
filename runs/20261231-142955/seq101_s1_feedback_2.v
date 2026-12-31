module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state; // State encoding: 0=Idle, 1='1', 2='10'
  reg        found_reg;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 3'd0;
      found_reg <= 1'b0;
    end else begin
      case (state)
        3'd0: // Idle, expecting '1'
          if (in == 1'b1)
            state <= 3'd1;
          else
            state <= 3'd0;
          found_reg <= 1'b0;

        3'd1: // Saw '1', expecting '0'
          if (in == 1'b0)
            state <= 3'd2;
          else if (in == 1'b1)
            state <= 3'd1; // Overlap: sequence restarts at the new '1'
          else
            state <= 3'd0;
          found_reg <= 1'b0;

        3'd2: // Saw '10', expecting final '1'
          if (in == 1'b1) begin
            state <= 3'd0;
            found_reg <= 1'b1;
          end else begin
            if (in == 1'b0)
              state <= 3'd0; // Reset to idle if we got '0' after '10'
            else
              state <= 3'd1; // If input is '1', start over from '1'
          end

        default:
          state <= 3'd0;
          found_reg <= 1'b0;
      endcase
    end
  end

  assign found = found_reg;

endmodule
