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
      // Cannot assign to 'done' here as it is a wire, but we can set up the logic for the next cycle or use an intermediate reg if needed.
      // However, since done is a wire, we must drive it via continuous assignment or assign to a reg and assign wire from reg.
      // To keep structure simple without extra regs, we will change 'done' definition in interface? 
      // No, interface is fixed. So we must use a continuous assignment for 'done'.
    end else begin
      case (state)
        0: // Idle
          if (start == 1'b1) begin
            state   <= 1;
            cnt     <= 3'd0;
            data    <= 4'd0;
          end else begin
            state   <= 0;
            cnt     <= 3'd0;
            data    <= 4'd0;
          end

        1: // Receiving
          if (cnt < 3'd3) begin
            cnt <= cnt + 1;
            data[3-cnt] <= in;
          end else begin
            // Fourth bit just sampled
            state   <= 2;
            cnt     <= 3'd0;
          end

        2: // Done state (holds for 1 cycle)
          begin
            state   <= 0;
            cnt     <= 3'd0;
            // data is held naturally
          end
      endcase
    end
  end

  assign done = (state == 2);

endmodule
