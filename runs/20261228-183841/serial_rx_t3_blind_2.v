module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [3:0] state;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 2'b00;
      data  <= 4'd0;
      done  <= 1'b0;
    end else begin
      case (state)
        2'b00: begin // Idle
          if (start) begin
            state <= 2'b01;
          end
        end
        2'b01: begin // Receive bit 1 (MSB)
          data[3] <= in;
          state   <= 2'b10;
        end
        2'b10: begin // Receive bit 2
          data[2] <= in;
          state   <= 2'b11;
        end
        2'b11: begin // Receive bit 3
          data[1] <= in;
          state   <= 2'b00;
          done     <= 1'b1;
        end
      endcase
    end
  end

  always @(posedge clk) begin
    if (state == 2'b11) begin
      done <= 1'b0;
    end
  end

endmodule
