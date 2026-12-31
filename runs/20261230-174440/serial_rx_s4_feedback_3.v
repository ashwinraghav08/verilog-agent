module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg        [3:0] data,
  output wire       done
);

  reg [1:0] state;

  // State encoding
  // 00: IDLE
  // 01: BIT_0 (MSB)
  // 10: BIT_1
  // 11: BIT_2 (LSB, last bit received)
  
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 2'b00;
      data  <= 4'd0;
    end else begin
      case (state)
        2'b00: begin // IDLE
          if (start)
            state <= 2'b01;
          else
            state <= 2'b00;
        end

        2'b01: begin // BIT_0 (MSB)
          data[3] <= in;
          state   <= 2'b10;
        end

        2'b10: begin // BIT_1
          data[2] <= in;
          state   <= 2'b11;
        end

        2'b11: begin // BIT_2 (LSB)
          data[1] <= in;
          state   <= 2'b00;
        end
        
        default: begin
          state <= 2'b00;
          data  <= 4'd0;
        end
      endcase
    end
  end

  // done is high when we have received all 4 bits (state transitions from BIT_2 to IDLE)
  // This happens on the clock cycle immediately following the sampling of the last bit.
  assign done = (state == 2'b00 && data[3:1] != in);

endmodule
