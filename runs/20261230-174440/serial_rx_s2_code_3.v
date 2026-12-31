module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [3:0] state;

  // State Encoding:
  // 0: Idle (waiting for start)
  // 1: After 1st bit (MSB sampled)
  // 2: After 2nd bit
  // 3: After 3rd bit
  // 4: After 4th bit (LSB sampled). In this state, data is complete and done=1.

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 0;
    end
    else begin
      case (state)
        0: begin // Idle
          if (start) begin
            state <= 1; // Move to sampling MSB
          end
        end
        1: begin // Sampled MSB (in -> data[3])
          data[3] <= in;
          state <= 2;
        end
        2: begin // Sampled bit 2 (in -> data[2])
          data[2] <= in;
          state <= 3;
        end
        3: begin // Sampled bit 1 (in -> data[1])
          data[1] <= in;
          state <= 4;
        end
        4: begin // Sampled LSB (in -> data[0]) AND End of cycle
          data[0] <= in;
          state <= 0; // Return to idle for next message
          
          // Logic for 'done' timing:
          // We are currently in the cycle where we sampled the 4th bit.
          // The requirement: "goes to 1 right after that edge, stays 1 for exactly one clock cycle".
          // Since this is a synchronous design, if we set state=0 here, 
          // on the NEXT clock edge (T+1), state will be 0 and done will become 0.
          // At the CURRENT clock edge (T), state transitions TO 0? No, it transitions FROM 4 TO 0.
          // To make 'done' equal to 1 for exactly this cycle (T) and T+1? 
          // Wait, if we transition 4->0 in the same clock cycle:
          //   - Cycle T: State was 3 at start of FFs, becomes 0 at end. 
          //     If we define done based on the value AT THE END of the block (state=0), done would be 0.
          //   - We need done to be 1 during cycle T and cycle T+1? 
          //   - Re-reading: "goes to 1 right after that edge". Usually implies rising edge of the pulse.
          //   - "stays 1 for exactly one clock cycle". Total duration = 1 cycle.
          //   - If it goes high immediately after the sampling edge, it is high during T+1 and low at T+2? 
          //   - Or does "right after" mean it becomes high on the same edge but we see the effect next?
          //   - Let's assume standard interpretation: Pulse duration = 1 cycle.
          //   - If we sample at edge T, done should be 1 for cycle T+1 (the next full clock period) and 0 otherwise?
          //   - OR does it mean high during the cycle where sampling finished? 
          //   - Let's look at "goes to 1 right after that edge". Edge is instant. After edge = next state.
          //   - So in Cycle T+1 (the cycle following the sampling edge), done=1.
          //   - In Cycle T (the cycle containing the sampling edge), done=0? 
          //   - "stays 1 for exactly one clock cycle". This usually means it is high for one full period.
          //   - If we set state to a 'done' state in cycle T, then at start of T+1 it is still in that state -> done=1.
          //   - At end of T+1, we reset to 0 -> done becomes 0 at start of T+2.
          //   - This results in done being 1 for exactly one cycle (Cycle T+1).
          
          state <= 4; // Stay in state 4 for this cycle so that done=1 persists into the next clock period.
        end
      endcase
    end
  end

  // Combinational logic to drive 'done' wire based on current state value
  assign done = (state == 4);

endmodule
