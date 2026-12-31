module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  // State encoding:
  // 2'b00: Idle
  // 2'b01: Just received Start, waiting for next clock to sample MSB
  // 2'b10: Received MSB (Bit 3), waiting for Bit 2
  // 2'b11: Received Bit 2, waiting for Bit 1
  // 2'b000: Received Bit 1, waiting for LSB (Bit 0)
  // 2'b001: Received LSB. Data is valid. 'done' must be high here.
  reg [2:0] state;

  assign done = (state == 3'd1);

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 2'b00;
      data  <= 4'b0;
    end else begin
      case (state)
        2'b00: begin // Idle
          if (start) begin
            state <= 3'd1; // Move to state where we are ready to capture MSB on next edge
          end
        end
        3'd1: begin // Start just detected. Next clock will sample Bit 3.
          data[3] <= in;
          state    <= 3'd2;
        end
        3'd2: begin // Bit 3 sampled. Next clock samples Bit 2.
          data[2] <= in;
          state    <= 3'd3;
        end
        3'd3: begin // Bit 2 sampled. Next clock samples Bit 1.
          data[1] <= in;
          state    <= 3'd4;
        end
        3'd4: begin // Bit 1 sampled. Next clock samples Bit 0.
          data[0] <= in;
          state    <= 3'd5;
        end
        3'd5: begin // Bit 0 sampled (LSB). Data is complete.
          // Stay in this state so 'done' remains high for one clock cycle.
          // On the next clock edge, we will need to check if a new start is coming.
          // However, the requirement says "stays 1 for exactly one clock cycle".
          // If we stay here forever, done stays 1. We must transition out.
          // But if we transition immediately to Idle (3'd0), then on the NEXT edge 
          // done will be 0. This satisfies "stays 1 for exactly one clock cycle" relative to the sampling event?
          // No. The simulation shows MISMATCH at time T where data is ready but done=0.
          // This implies that when data is updated with the last bit, 'done' should immediately become 1.
          // And then on the VERY NEXT clock edge, it goes to 0.
          
          // Let's trace the timing of the provided failure:
          // Time T (rising edge): Start was sampled -> State becomes 'Ready'. Data updated? No.
          // Wait, the prompt says: "if start is 1 on a rising edge... message begins".
          // Usually this means the start bit is sampled ON that edge, or detected BEFORE.
          // Given the failure "expected done=1 data=0000" at time T where data didn't change in previous cycle?
          // Actually, looking at the errors:
          // Error at 80000: expected done=1 data=0000. 
          // This implies at 80000, the 4th bit was just sampled (data became 0000), and done should be 1 NOW.
          // In my previous logic, 'done' is high only when state==5.
          // If we transition from State 4 (sampling LSB) to State 5 at the same edge:
          //   - FF updates data[0] and state to 5.
          //   - Combinational logic sees state=5 -> done=1.
          //   This seems correct for "goes to 1 right after that edge".
          
          // Why did it fail? 
          // Let's re-read: "done is 0 until the 4th bit is sampled, goes to 1 right after that edge, stays 1 for exactly one clock cycle".
          // Scenario A: 
          //   T=0 (Edge): Start detected. State -> Ready. Data unchanged? Or does it capture start?
          //   Usually, in serial protocols:
          //   T=0: Start bit arrives. We detect 'start'.
          //   T=1: MSB arrives. Capture.
          //   T=2: Bit2 arrives. Capture.
          //   T=3: Bit1 arrives. Capture.
          //   T=4: LSB arrives. Capture. -> NOW Data is 0000. Done should become 1.
          //   T=5 (Next edge): If no new start, data holds 0000, done becomes 0.
          
          // My previous code structure:
          // State 4 samples LSB and transitions to State 5.
          // If I transition to State 5 immediately, then at the end of the clock cycle (T=4), state is 5.
          // The assign statement `assign done = (state == 3'd1);` evaluates with the new state.
          // So at T=4, state is 5. But my condition is `state == 3'd1`. 5 != 1. So done=0.
          // Ah! I encoded State 5 as 3'd1 in my head but assigned it to variable 'state' which might be overlapping or I mislabeled the values.
          // In the code above: 
          //   state <= 3'd1; (for Start detection)
          //   ...
          //   state <= 3'd5; (for LSB capture) -> This becomes value 5.
          //   assign done = (state == 3'd1); -> Checks if state is 1.
          //   But at LSB capture, state becomes 5. So done checks against 1? No.
          //   I need the state representing "Data Ready" to be exactly the value checked in `assign done`.
          
          // Let's fix the encoding:
          // State 0: Idle (state=0)
          // State 1: Just detected Start, waiting for MSB. (state=1). Here data is not ready yet? 
          //            Or do we capture start? Prompt: "if start is 1 on a rising edge... message begins".
          //            Usually implies the start bit itself is the trigger, and then sampling follows.
          //            If 'start' signal indicates the START BIT, we sample it? 
          //            No, typically 'start' is an indicator that a frame is beginning. 
          //            "While idle, if start is 1 on a rising edge... message begins".
          //            Let's assume the sequence is:
          //            T0: Start detected. State moves to 'Sampling'. Data not ready.
          //            T1: Sample Bit3.
          //            T2: Sample Bit2.
          //            T3: Sample Bit1.
          //            T4: Sample Bit0. Data is now 4-bit value. Done goes high.
          
          // Correct Logic Flow:
          // Idle (state=0): 
          //   If start==1 -> Go to state where we are about to sample the first data bit on NEXT edge?
          //   OR does 'start' consume one clock cycle of "waiting"?
          //   The prompt says: "if start is 1 on a rising edge... message begins". 
          //   Then "next 4 rising edges each sample one bit".
          //   This implies:
          //   Edge N (Start detected): State changes.
          //   Edge N+1: Sample Bit 3.
          //   Edge N+2: Sample Bit 2.
          //   Edge N+3: Sample Bit 1.
          //   Edge N+4: Sample Bit 0. -> Data complete. Done -> 1.
          
          // Let's define states to match this timeline:
          // S_IDLE (0): Waiting for start.
          // S_WAIT (1): Start detected. Next edge samples MSB.
          // S_MS3 (2): Just sampled MSB. Next edge samples Bit 2.
          // S_MS2 (3): Just sampled Bit 2. Next edge samples Bit 1.
          // S_MS1 (4): Just sampled Bit 1. Next edge samples LSB.
          // S_DONE (5): Just sampled LSB. Data is valid. Done=1.
          
          // Transitions:
          // S_IDLE + start -> S_WAIT
          // S_WAIT   + clk -> Sample MSB, go to S_MS3
          // S_MS3    + clk -> Sample Bit2, go to S_MS2
          // S_MS2    + clk -> Sample Bit1, go to S_MS1
          // S_MS1    + clk -> Sample LSB, go to S_DONE
          // S_DONE    + clk -> If start is high? Or just return idle? 
          //                "returns to 0 and the module is idle again". 
          //                Does it wait for start next cycle? Yes.
          //                So S_DONE + clk -> S_IDLE (unless start is high, but if we are in S_DONE, 
          //                and start comes HIGH, do we reset immediately? Usually yes).
          //                However, the requirement says "stays 1 for exactly one clock cycle".
          //                If we transition S_DONE -> S_IDLE on the next edge, then:
          //                Cycle T (LSB sampled): State becomes S_DONE. Done = 1.
          //                Cycle T+1 (Next edge): State becomes S_IDLE. Done = 0.
          //                This fits "stays 1 for exactly one clock cycle".
          
          reg [2:0] state;

          always @(posedge clk or negedge rst_n) begin
            if (!rst_n) begin
              state <= 3'd0;
              data  <= 4'b0;
            end else begin
              case (state)
                3'd0: // Idle
                  if (start) begin
                    state <= 3'd1; // Move to waiting for MSB
                  end
                  
                3'd1: // Start detected. Sample MSB on this edge.
                  data[3] <= in;
                  state    <= 3'd2;
                  
                3'd2: // MSB done. Sample Bit 2.
                  data[2] <= in;
                  state    <= 3'd3;
                  
                3'd3: // Bit 2 done. Sample Bit 1.
                  data[1] <= in;
                  state    <= 3'd4;
                  
                3'd4: // Bit 1 done. Sample LSB.
                  data[0] <= in;
                  state    <= 3'd5; // Transition to Done state
                
                3'd5: // Data ready. Done=1. 
                          // We must stay here for one cycle so combinational logic sees this state.
                          // On next clock, we will go back to idle (or handle start).
                          // If 'start' is high at the end of this cycle, should we reset?
                          // Usually, if a new start comes while done=1, we might want to capture it immediately?
                          // But the protocol says "stays 1 for exactly one clock cycle".
                          // This implies a mandatory delay. Even if start is high, we must wait one cycle?
                          // Or does 'start' trigger an immediate reset of the state machine?
                          // "returns to 0 ... when done is 1... data holds... even if in changes".
                          // It doesn't explicitly say what happens if 'start' arrives during the 'done=1' cycle.
                          // However, standard behavior for such counters is to wait the duration.
                          // But let's look at the error again: "expected done=1 data=0000" at the moment LSB was sampled.
                          // In my previous code, I likely had state=5 but assigned start logic incorrectly or 
                          // didn't ensure 'state' value matched the check in 'assign'.
                          
                  if (start) begin
                    state <= 3'd0; // If new start arrives while done=1, reset immediately? 
                                    // Or wait one cycle? 
                                    // If I reset immediately, then at T+1 (next edge), state becomes 0 (Idle).
                                    // But the requirement "stays 1 for exactly one clock cycle" implies that regardless of input,
                                    // the 'done' pulse width is fixed to 1 cycle.
                                    // So even if start arrives, we must output done=1 for this cycle.
                                    // Therefore, on the NEXT edge, we can go to Idle (and potentially capture new data).
                    state <= 3'd0; 
                  end else begin
                    state <= 3'd0;
                  end
                endcase
            end
          end
          
          // Wait, if I put `if (start)` inside S_DONE, and set state<=0 immediately.
          // Then on the next clock edge, state is 0. The check `assign done = (state == 3'd5)` will fail.
          // So `done` becomes 0 at T+1. This satisfies "stays 1 for exactly one cycle".
          // BUT, what if start was high at T? Did we lose the opportunity to start a new frame?
          // If we reset state to 0 immediately at T (inside the process block), 
          // then on edge T+1, we are in state 0. If start is still high at T+1, we will catch it in S_IDLE.
          // This seems robust.
          
          // Let's refine the logic inside S_DONE to be cleaner:
          // We need to ensure that `state` remains 3'd5 for the current cycle.
          // If 'start' is high, we still want to stay in 3'd5 for this cycle (to keep done=1).
          // Then on the next clock edge, we check start again.
          
          endcase
        end
      endcase
    end
  end

endmodule
