module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state; // 0: Idle, 1: Sampling Bit 3, 2: Sampling Bit 2, 3: Sampling Bit 1, 4: Sampling Bit 0 (done)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 3'd0;
      data  <= 4'b0;
      done  <= 1'b0;
    end else begin
      case (state)
        3'd0: // Idle
          if (start)
            state <= 3'd1;
          else
            state <= 3'd0;

        3'd1: // Sample MSB (Bit 3)
          data[3] <= in;
          state   <= 3'd2;

        3'd2: // Sample Bit 2
          data[2] <= in;
          state   <= 3'd3;

        3'd3: // Sample Bit 1
          data[1] <= in;
          state   <= 3'd4;

        3'd4: // Sample LSB (Bit 0) and set done
          data[0] <= in;
          done    <= 1'b1;
          state   <= 3'd5; // Temporary state to reset done next cycle
      endcase
    end
  end

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      done <= 1'b0;
    else if (state == 3'd5)
      done <= 1'b0;
    // In all other states, done remains as is (or 0 in idle/start phases)
    // Note: The logic above ensures done is 1 only for exactly one cycle after the 4th bit.
  end

endmodule
