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
  parameter SHIFT = 2'b01;
  parameter DONE  = 2'b10;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      data  <= 4'd0;
      done  <= 0;
    end else begin
      case (state)
        IDLE: begin
          if (start) begin
            state <= SHIFT;
          end
        end
        SHIFT: begin
          data <= {data[2:0], in};
          if (!in) begin // Wait, logic check: we need 4 bits. The prompt says "next 4 rising edges". 
                          // Actually, the standard flow is: Start -> Shift 1 -> Shift 2 -> Shift 3 -> Done.
                          // Let's re-evaluate state machine depth.
                          // State IDLE: Detect start.
                          // Next edge: Sample bit 3 (MSB). Move to state holding 1 bit? Or just count?
                          // The prompt says: "next 4 rising edges each sample one bit".
                          // Edge 1 (after start): Sample MSB.
                          // Edge 2: Sample next.
                          // Edge 3: Sample next.
                          // Edge 4: Sample LSB. Then done=1.
                          
                          // Let's refine the state machine to be precise.
                          // State 0: Idle.
                          // State 1: Received MSB (after 1st edge post-start).
                          // State 2: Received 2nd bit.
                          // State 3: Received 3rd bit.
                          // State 4: Received LSB (done condition met next cycle).
                          
                          // Revised Plan:
                          // IDLE -> (start=1) -> SHIFT_1 -> (edge) -> SHIFT_2 -> ... -> SHIFT_4 -> DONE -> IDLE
                          // This requires 5 states or a counter. Let's use a counter for simplicity and robustness.
                          
                          // Counter approach:
                          // count = 0 (Idle)
                          // start=1 at idle -> count becomes 1 (Shift 1st bit)
                          // On next edges, increment count until 4.
                          // When count reaches 4, sample last bit, set done=1, then reset count to 0 on next edge?
                          // Prompt: "done is 0 until the 4th bit is sampled, goes to 1 right after that edge".
                          // So:
                          // Edge N (Start detected): Start message.
                          // Edge N+1: Sample MSB. Count=1.
                          // Edge N+2: Sample Bit2. Count=2.
                          // Edge N+3: Sample Bit3. Count=3.
                          // Edge N+4: Sample LSB. Count=4. Set done=1.
                          // Next Edge (N+5): Reset count to 0, set done=0.
                          
                          // Let's implement with a state register for clarity.
                          // States: IDLE, S1, S2, S3, S4_Done, S4_Reset?
                          // Better: 
                          // State 0: Idle.
                          // State 1: Shift MSB.
                          // State 2: Shift Bit2.
                          // State 3: Shift Bit3.
                          // State 4: Shift LSB & Set Done=1 for next cycle.
                          
                          if (start) begin
                            state <= SHIFT_1;
                          end else if (state == SHIFT_4) begin
                            state <= IDLE;
                          end else begin
                            state <= {state[1], state[0] + 1'b1}; // Simple increment logic needs care.
                          end
                          
                          // Let's write the logic explicitly to avoid synthesis issues with arithmetic on states.
                          case (state)
                            IDLE: if (start) state <= SHIFT_MSB;
                            SHIFT_MSB: begin
                              data[3] <= in;
                              state <= SHIFT_B2;
                            end
                            SHIFT_B2: begin
                              data[2] <= in;
                              state <= SHIFT_B3;
                            end
                            SHIFT_B3: begin
                              data[1] <= in;
                              state <= SHIFT_LSB;
                            end
                            SHIFT_LSB: begin
                              data[0] <= in;
                              // After sampling LSB, we are done for this cycle.
                              // But we need to handle the "done" signal timing and reset for next msg.
                              // The prompt says: "goes to 1 right after that edge".
                              // So in the cycle where LSB is sampled, done becomes 1.
                              // In the NEXT cycle, done must be 0.
                              // So we need a state that holds "Done=1" for one cycle, then goes back to Idle.
                              state <= DONE_HOLD;
                            end
                            DONE_HOLD: begin
                              state <= IDLE;
                            end
                          endcase
                    end
                  end
                end
          end
        end

  // Output logic
  assign done = (state == DONE_HOLD) ? 1'b1 : 1'b0;

endmodule
