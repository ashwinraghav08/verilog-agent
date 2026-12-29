module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] cnt;
  reg       state; // 0: idle, 1: receiving, 2: done (latched)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state   <= 0;
      cnt     <= 3'd0;
      data    <= 4'd0;
      done    <= 0;
    end else begin
      case (state)
        0: // Idle
          if (start == 1'b1) begin
            state   <= 1;
            cnt     <= 3'd0;
            data    <= 4'd0;
            done    <= 0;
          end else begin
            state   <= 0;
            cnt     <= 3'd0;
            data    <= 4'd0;
            done    <= 0;
          end

        1: // Receiving
          if (cnt < 3'd3) begin
            cnt <= cnt + 1;
            data[3-cnt] <= in;
            done <= 0;
          end else begin
            // Fourth bit just sampled
            state   <= 2;
            cnt     <= 3'd0;
            done    <= 1;
            // data holds the value, do not reset it here
          end

        2: // Done state (holds for 1 cycle)
          begin
            state   <= 0;
            cnt     <= 3'd0;
            done    <= 0;
            // Data is held here naturally as 'data' is a reg and not assigned in this branch
          end
      endcase
    end
  end

endmodule
