module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state;
  parameter S_IDLE = 3'b000;
  parameter S_WAIT_START = 3'b001; // Wait for the rising edge of start? No, spec says "if start is 1 on a rising edge".
  // Interpretation: Sample 'start' at posedge clk. If 1, begin sequence.
  parameter S_SAMPLE_3 = 3'b010; // MSB (bit 3)
  parameter S_SAMPLE_2 = 3'b011; // Bit 2
  parameter S_SAMPLE_1 = 3'b100; // Bit 1
  parameter S_SAMPLE_0 = 3'b101; // LSB (bit 0)
  parameter S_DONE_PULSE = 3'b110;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= S_IDLE;
      data <= 4'b0;
    end else begin
      case (state)
        S_IDLE: begin
          if (start)
            state <= S_WAIT_START;
          else
            state <= S_IDLE;
        end

        S_WAIT_START: begin
          // We are here because 'start' was 1 on the previous edge.
          // Now we must sample the first bit (MSB) on this edge.
          data[3] <= in;
          state <= S_SAMPLE_2;
        end

        S_SAMPLE_3: begin
          data[3] <= in;
          state <= S_SAMPLE_2;
        end

        S_SAMPLE_2: begin
          data[2] <= in;
          state <= S_SAMPLE_1;
        end

        S_SAMPLE_1: begin
          data[1] <= in;
          state <= S_SAMPLE_0;
        end

        S_SAMPLE_0: begin
          data[0] <= in;
          state <= S_DONE_PULSE;
        end

        S_DONE_PULSE: begin
          // Pulse done for exactly one cycle, then return to idle
          state <= S_IDLE;
        end

        default: state <= S_IDLE;
      endcase
    end
  end

  assign done = (state == S_DONE_PULSE);

endmodule
