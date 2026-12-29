module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state;

  // State encoding
  // 0: IDLE
  // 1: START_DETECTED (waiting for first bit)
  // 2: BIT_1_SAMPLED
  // 3: BIT_2_SAMPLED
  // 4: BIT_3_SAMPLED
  // 5: DONE

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 0;
      data  <= 4'b0000;
      done  <= 0;
    end else begin
      case (state)
        0: begin // IDLE
          if (start) begin
            state <= 1;
            data  <= 4'b0000;
          end else begin
            state <= 0;
          end
        end

        1: begin // START_DETECTED
          state <= 2;
          data  <= {in, data[3:1]}; // Shift in MSB first
        end

        2: begin // BIT_1_SAMPLED
          if (start) begin
            state <= 0;
          end else begin
            state <= 3;
            data  <= {in, data[3:1]};
          end
        end

        3: begin // BIT_2_SAMPLED
          if (start) begin
            state <= 0;
          end else begin
            state <= 4;
            data  <= {in, data[3:1]};
          end
        end

        4: begin // BIT_3_SAMPLED
          if (start) begin
            state <= 0;
          end else begin
            state <= 5;
            data  <= {in, data[3:1]};
          end
        end

        5: begin // DONE
          done   <= 1;
          if (start) begin
            state <= 0;
            done  <= 0;
          end else begin
            state <= 0;
            done  <= 0;
          end
        end

        default: begin
          state <= 0;
          data  <= 4'b0000;
          done  <= 0;
        end
      endcase
    end
  end

  // Assign done output based on state machine logic to ensure correct timing
  // The state machine sets done=1 in state 5, but we need it to be 0 in states 0-4 and 5 (next cycle)
  // However, the requirement says: "done is 0 until the 4th bit is sampled, goes to 1 right after that edge"
  // My FSM above sets done=1 in state 5. But I need to ensure it returns to 0 immediately if start comes early?
  // Let's refine the logic to strictly follow the timing:
  // - Idle: done = 0
  // - During bit shifting (states 1,2,3,4): done = 0
  // - After 4th bit sampled (state 5): done = 1 for exactly one cycle.

  assign done = (state == 5);

endmodule
