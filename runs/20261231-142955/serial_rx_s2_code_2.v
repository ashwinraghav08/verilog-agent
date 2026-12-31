module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state; // 0: Idle, 1: Receive MSB, 2: Receive Bit1, 3: Receive Bit2, 4: Receive LSB

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 2'b00;
      data  <= 4'b0000;
      done  <= 0;
    end
    else begin
      case (state)
        2'b00: // Idle State
          if (start)
            state <= 3'd1; // Transition to receiving MSB on the next cycle
          else
            state <= 2'b00;
            
        3'd1: // Receive MSB (bit 3)
          data[3] <= in;
          state   <= 3'd2;

        3'd2: // Receive Bit 1
          data[2] <= in;
          state   <= 3'd3;

        3'd3: // Receive Bit 2
          data[1] <= in;
          state   <= 3'd4;

        3'd4: // Receive LSB (bit 0) - The last bit
          data[0] <= in;
          done    <= 1b1;
          state   <= 2'b00; // Return to idle immediately after sampling the last bit
      endcase
    end
  end

endmodule
