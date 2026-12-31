module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state; // 0: Idle, 1: Shift 1, 2: Shift 2, 3: Shift 3

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data   <= 4'd0;
      done   <= 0;
      state  <= 3'd0;
    end else begin
      case (state)
        3'd0: begin // Idle
          if (start) begin
            state <= 3'd1;
          end
        end
        3'd1: begin // Sample bit 0 (MSB, index 3)
          data[3] <= in;
          state   <= 3'd2;
        end
        3'd2: begin // Sample bit 1 (index 2)
          data[2] <= in;
          state   <= 3'd3;
        end
        3'd3: begin // Sample bit 2 (index 1)
          data[1] <= in;
          state   <= 3'd4;
        end
        3'd4: begin // Sample bit 3 (LSB, index 0)
          data[0] <= in;
          done    <= 1;
          state   <= 3'd0; // Reset state to Idle for next cycle
        end
      endcase
    end
  end

endmodule
