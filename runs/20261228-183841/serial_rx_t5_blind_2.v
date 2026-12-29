module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state; 
  // State encoding:
  // 0: Idle
  // 1: Received MSB (Bit 3)
  // 2: Received Bit 2
  // 3: Received Bit 1
  // 4: Received LSB (Bit 0), prepare to set done next cycle
  // 5: Done state (done=1, hold data for 1 cycle)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 2'b00;
      data  <= 4'd0;
      done  <= 1'b0;
    end else begin
      case (state)
        2'b00: // Idle
          if (start)
            state <= 2'b01; // Next cycle sample MSB
          else
            state <= 2'b00;

        2'b01: // Sample MSB (Bit 3)
          data[3] <= in;
          state   <= 2'b10;

        2'b10: // Sample Bit 2
          data[2] <= in;
          state   <= 2'b11;

        2'b11: // Sample Bit 1
          data[1] <= in;
          state   <= 2'b00; // Move to LSB sampling next cycle? No, let's re-evaluate the count.
      endcase
    end
  end

endmodule
