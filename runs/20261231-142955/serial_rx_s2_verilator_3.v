module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state; // 0: Idle, 1: Bit3 (MSB), 2: Bit2, 3: Bit1, 4: Bit0 (LSB)/Done

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 3'd0;
      data  <= 4'b0000;
      done  <= 0;
    end
    else begin
      case (state)
        3'd0: // Idle
          if (start)
            state <= 3'd1; // Transition to receive MSB
          else
            state <= 3'd0;

        3'd1: // Receive MSB (Bit 3) on next edge
          data[3] <= in;
          state   <= 3'd2;

        3'd2: // Receive Bit 2 on next edge
          data[2] <= in;
          state   <= 3'd3;

        3'd3: // Receive Bit 1 on next edge
          data[1] <= in;
          state   <= 3'd4;

        3'd4: // Receive LSB (Bit 0) on next edge
          data[0] <= in;
          done    <= 1;
          state   <= 3'd0; // Return to idle immediately after sampling

        default:
          state <= 3'd0;
      endcase
    end
  end

endmodule
