module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  // State encoding:
  // IDLE = 2'b00
  // WAIT_1 = 2'b01 (After Start, waiting for MSB)
  // CAPT_1 = 2'b10 (Captured MSB, waiting for next bit)
  // CAPT_2 = 2'b11 (Captured Bit 2, waiting for next bit)
  // CAPT_3 = 2'b100 (Captured Bit 1, waiting for LSB)
  // DONE  = 2'b101 (LSB captured. data is valid. done=1. Next cycle returns to IDLE)

  reg [2:0] state;

  assign done = (state == 3'b101);

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 2'b00;
      data <= 4'b0;
    end else begin
      case (state)
        3'b00: begin // IDLE
          if (start) begin
            state <= 3'b01;
          end
        end

        3'b01: begin // WAIT_1 (Ready to capture MSB on next edge)
          data[3] <= in;
          state   <= 3'b10;
        end

        3'b10: begin // CAPT_1 (Just captured MSB, capturing Bit 2 next)
          data[2] <= in;
          state   <= 3'b11;
        end

        3'b11: begin // CAPT_2 (Just captured Bit 2, capturing Bit 1 next)
          data[1] <= in;
          state   <= 3'b100;
        end

        3'b100: begin // CAPT_3 (Just captured Bit 1, capturing LSB next)
          data[0] <= in;
          state   <= 3'b101;
        end

        3'b101: begin // DONE (LSB just captured. Data is valid. done=1.)
          state <= 3'b00;
        end
      endcase
    end
  end

endmodule
