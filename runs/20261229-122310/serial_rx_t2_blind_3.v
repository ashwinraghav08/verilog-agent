module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state; // 0: Idle, 1: Received bit 3 (MSB), 2: bit 2, 3: bit 1, 4: bit 0 (LSB)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state   <= 2'b00;
      data    <= 4'b0000;
      done    <= 1'b0;
    end else begin
      case (state)
        2'b00: // Idle
          if (start) begin
            state   <= 2'b01;
            data    <= 4'b0000;
            done    <= 1'b0;
          end
        2'b01: // Capture MSB
          data[3] <= in;
          state   <= 2'b10;
        2'b10: // Capture bit 2
          data[2] <= in;
          state   <= 2'b11;
        2'b11: // Capture bit 1
          data[1] <= in;
          state   <= 2'b00; // Move to done state logic
          // Note: We will handle the 'done' pulse generation here or via a separate counter/state.
          // To ensure 'done' is high for exactly one cycle after the 4th bit, we need a specific state for the pulse.
          state   <= 2'b01; // Re-enter idle but trigger done logic? No, let's use a dedicated state for the pulse.
      endcase
    end
  end

endmodule
