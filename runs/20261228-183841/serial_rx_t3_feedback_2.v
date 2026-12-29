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
      data  <= 4'b0000;
      // done is a wire, cannot be assigned in procedural block
      // It will be driven by the combinational logic below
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
          data[0] <= in; // Capture the 4th bit (LSB) here to complete the 4-bit word
          state    <= IDLE;
        end
      endcase
    end

    // Combinational logic for 'done' output
    // done is 1 only when state transitions from BIT_2 to BIT_1 on the clock edge
    // which corresponds to the completion of the 4th bit sampling.
    if (state == BIT_2) begin
      // We are in the state where we just finished sampling the 3rd bit (MSB is done, 2nd and 3rd pending)
      // Actually, let's re-evaluate the timing based on the requirement:
      // "done goes to 1 right after that edge" (the edge that samples the 4th bit).
      // The state transition happens at the clock edge.
      // If current state is BIT_2, next state is BIT_1. The 4th bit is sampled during this transition.
      // So done should be 1 if we are transitioning TO BIT_1? 
      // No, procedural assignments happen after the event. 
      // Let's use a separate combinational block for 'done' to avoid l-value errors and ensure correct timing.
    end

  end

  // Separate combinational block for the wire 'done'
  always @(*) begin
    if (state == BIT_1)
      done = 1;
    else
      done = 0;
  end

endmodule
