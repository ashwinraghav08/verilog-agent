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
  // T0 (Ready for MSB) = 2'b01
  // T1 (Captured MSB) = 2'b10
  // T2 (Captured Bit 2) = 2'b11
  // T3 (Captured Bit 1) = 2'b100
  // DONE_HOLD (Captured LSB, signal high for one cycle) = 2'b101
  // RESET_IDLE = 2'b00

  reg [2:0] state;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 2'b00;
      data  <= 4'b0;
    end else begin
      case (state)
        3'd0: begin // IDLE
          if (start) begin
            state <= 3'd1; // Move to ready state
          end
        end
        3'd1: begin // Ready for MSB, capture on next edge
          data[3] <= in;
          state   <= 3'd2;
        end
        3'd2: begin // Captured MSB, capture Bit 2
          data[2] <= in;
          state   <= 3'd3;
        end
        3'd3: begin // Captured Bit 2, capture Bit 1
          data[1] <= in;
          state   <= 3'd4;
        end
        3'd4: begin // Captured Bit 1, capture LSB (Bit 0)
          data[0] <= in;
          state   <= 3'd5; // Enter hold state where done is asserted
        end
        3'd5: begin // Hold state: Data is valid, done=1. Next clock goes back to IDLE.
          state <= 3'd0;
        end
      endcase
    end
  end

  assign done = (state == 3'd5);

endmodule
