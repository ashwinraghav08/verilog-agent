module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state_cnt;
  reg       state; // 0: idle, 1: receiving

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state     <= 0;
      state_cnt <= 3'd0;
      data      <= 4'd0;
      done      <= 0;
    end else begin
      if (state == 0) begin
        // Idle state
        if (start == 1'b1) begin
          state     <= 1;
          state_cnt <= 3'd0;
          data      <= 4'd0; // Reset data on start of new message
          done      <= 0;
        end else begin
          state     <= 0;
          state_cnt <= 3'd0;
          data      <= 4'd0;
          done      <= 0;
        end
      end else begin // Receiving state
        if (state_cnt < 3'd3) begin
          // Sample bits: MSB first
          state_cnt <= state_cnt + 1;
          data[3-state_cnt] <= in;
          done        <= 0;
        end else begin
          // 4th bit just sampled
          state_cnt <= 3'd0;
          done      <= 1;
          // State will return to idle on next clock edge implicitly via logic below or explicit transition
          // To ensure we go back to idle and reset data latch if needed, we handle the return in the next cycle logic
          // Actually, let's restructure for clarity: use a state machine with explicit states.
        end
      end
    end
  end

  // Let's rewrite using a cleaner FSM approach within the always block to strictly meet requirements
  // Requirement: done is 1 for exactly one clock cycle after the 4th bit.
  // Requirement: data must not change after that until the next message.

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
