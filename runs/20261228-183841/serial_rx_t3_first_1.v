module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg  [2:0] state;

  // State encoding: 0 = Idle, 1 = Start Detected, 2-4 = Sampling bits
  parameter IDLE = 0;
  parameter START_DETECTED = 1;
  parameter BIT_3 = 2;
  parameter BIT_2 = 3;
  parameter BIT_1 = 4;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      data  <= 0;
      done  <= 0;
    end else begin
      case (state)
        IDLE: begin
          if (start)
            state <= START_DETECTED;
          else
            state <= IDLE;
        end

        START_DETECTED: begin
          state <= BIT_3;
        end

        BIT_3: begin
          data[3] <= in;
          state   <= BIT_2;
        end

        BIT_2: begin
          data[2] <= in;
          state   <= BIT_1;
        end

        BIT_1: begin
          data[1] <= in;
          state   <= 0; // Transition to IDLE after last bit
        end
      endcase

      // Logic for 'done' output based on state transitions
      if (state == BIT_2)
        done <= 0;
      else if (state == BIT_1)
        done <= 1;
      else
        done <= 0;
    end
  end

endmodule
