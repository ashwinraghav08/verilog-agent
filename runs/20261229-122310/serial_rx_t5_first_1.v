module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state;
  parameter IDLE = 2'b00;
  parameter WAIT_START = 2'b01;
  parameter BIT_0 = 2'b10;
  parameter BIT_1 = 2'b11;
  parameter BIT_2 = 2'b00; // Reusing pattern logic or explicit count
  parameter DONE = 2'b10;

  // Let's use a counter approach for clarity: 0=Idle, 1=Start detected, 2-5=Bit sampling, 6=Done pulse
  reg [2:0] sm_state;
  parameter S_IDLE = 3'b000;
  parameter S_WAIT_START = 3'b001;
  parameter S_SAMPLE_3 = 3'b010; // MSB (bit 3)
  parameter S_SAMPLE_2 = 3'b011; // Bit 2
  parameter S_SAMPLE_1 = 3'b100; // Bit 1
  parameter S_SAMPLE_0 = 3'b101; // LSB (bit 0)
  parameter S_DONE_PULSE = 3'b110;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      sm_state <= S_IDLE;
      data     <= 4'b0;
      done     <= 0;
    end else begin
      case (sm_state)
        S_IDLE: begin
          if (start)
            sm_state <= S_WAIT_START;
          else
            sm_state <= S_IDLE;
          data <= 4'b0;
          done <= 0;
        end

        S_WAIT_START: begin
          // Wait for the next rising edge of clk to confirm start, then move to sampling
          if (start)
            sm_state <= S_SAMPLE_3;
          else
            sm_state <= S_WAIT_START;
          data <= 4'b0;
          done <= 0;
        end

        S_SAMPLE_3: begin
          // Sample MSB
          data[3] <= in;
          sm_state <= S_SAMPLE_2;
          done <= 0;
        end

        S_SAMPLE_2: begin
          // Sample bit 2
          data[2] <= in;
          sm_state <= S_SAMPLE_1;
          done <= 0;
        end

        S_SAMPLE_1: begin
          // Sample bit 1
          data[1] <= in;
          sm_state <= S_SAMPLE_0;
          done <= 0;
        end

        S_SAMPLE_0: begin
          // Sample LSB
          data[0] <= in;
          sm_state <= S_DONE_PULSE;
          done <= 1;
        end

        S_DONE_PULSE: begin
          // Pulse done for exactly one cycle, then return to idle
          done <= 0;
          sm_state <= S_IDLE;
        end

        default: sm_state <= S_IDLE;
      endcase
    end
  end

endmodule
