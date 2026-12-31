module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state; // 0:IDLE, 1:B0, 2:B1, 3:B2, 4:DONE/B3

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 0;
      data  <= 4'b0;
      done  <= 0;
    end
    else begin
      case (state)
        0: begin // Idle
          if (start)
            state <= 1;
        end
        1: begin // Sample MSB (bit 3)
          data[3] <= in;
          state   <= 2;
        end
        2: begin // Sample Bit 2
          data[2] <= in;
          state   <= 3;
        end
        3: begin // Sample Bit 1
          data[1] <= in;
          state   <= 4;
        end
        4: begin // Sample LSB (bit 0) and set done
          data[0] <= in;
          done    <= 1;
          state   <= 0; // Reset to idle for next message
        end
      endcase
    end
  end

endmodule
