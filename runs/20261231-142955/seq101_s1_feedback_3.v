module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;
  reg       found_reg;

  // State encoding:
  // 3'b000 = S0 (Idle)
  // 3'b001 = S1 (Saw '1')
  // 3'b010 = S2 (Saw '10')

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 3'd0;
      found_reg <= 1'b0;
    end else begin
      case (state)
        3'd0: begin // Idle, waiting for '1'
          if (in == 1'b1)
            state <= 3'd1;
          else
            state <= 3'd0;
          found_reg <= 1'b0;
        end

        3'd1: begin // Saw '1', waiting for '0'
          if (in == 1'b0)
            state <= 3'd2;
          else if (in == 1'b1)
            state <= 3'd1; // Overlap: the new '1' starts a new sequence
          else
            state <= 3'd0;
          found_reg <= 1'b0;
        end

        3'd2: begin // Saw '10', waiting for final '1'
          if (in == 1'b1) begin
            state <= 3'd0; // Match complete, reset to idle
            found_reg <= 1'b1;
          end else begin
            if (in == 1'b0)
              state <= 3'd0; // Reset to idle
            else
              state <= 3'd1; // Overlap: treat as just seeing a '1'
          end
        end

        default: begin
          state <= 3'd0;
          found_reg <= 1'b0;
        end
      endcase
    end
  end

  assign found = found_reg;

endmodule
