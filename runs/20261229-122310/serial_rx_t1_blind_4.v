module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state;

  // State encoding: 0 = IDLE, 1 = START_DETECTED, 2 = BIT_1, 3 = BIT_2, 
  //                 4 = BIT_3, 5 = DONE (ready to output)
  // Actually, let's simplify logic without complex state machine if possible, 
  // but the requirement "data must not change after that until the next message" 
  // implies we need to hold the value. A simple counter/state approach is safest.

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data   <= 4'd0;
      done   <= 0;
      state  <= 0; // IDLE
    end else begin
      case (state)
        0: begin // IDLE
          if (start) begin
            state <= 1; // Move to start detection phase immediately? 
            // Wait, spec says: "if start is 1 on a rising edge... a message begins. The next 4 rising edges..."
            // This implies the sampling starts AFTER the clock cycle where start=1 was detected.
            // So in the same cycle as start=1, we don't sample 'in'. We just set up for sampling.
            // Let's refine states:
            // 0: Idle
            // 1: Start detected (waiting for first bit)
            // 2: Sampling bit 0 (MSB)
            // 3: Sampling bit 1
            // 4: Sampling bit 2
            // 5: Sampling bit 3 (LSB) -> After this, done=1
          end
        1: begin // Start detected in previous cycle. Sampling starts now.
          if (start) begin
             // If start is still high, stay here or move to sampling?
             // "The next 4 rising edges each sample one bit". 
             // This usually means the edge that detects start does NOT sample a bit.
             // The subsequent 4 edges do.
             // So if we are in state 1 (start was seen), and start is still 1, 
             // we should not sample yet? Or does "next 4" imply immediate next 4?
             // Interpretation: 
             // Cycle N: start=1 -> Enter State 1. Do not sample 'in'.
             // Cycle N+1: Sample bit 0.
             // Cycle N+2: Sample bit 1.
             // ...
             if (!start) begin
                state <= 2;
             end
          end
        2: begin // Sampling MSB
          data[3] <= in;
          state   <= 3;
        3: begin // Sampling bit 1
          data[2] <= in;
          state   <= 4;
        4: begin // Sampling bit 2
          data[1] <= in;
          state   <= 5;
        5: begin // Sampling LSB
          data[0] <= in;
          // After this, done becomes 1. State goes to a "done" state or just handle done logic.
          state   <= 6; 
        6: begin // Done state (holds data, done=1)
          // Hold data and state until reset or new start?
          // Spec: "done is 0 until the 4th bit is sampled, goes to 1 right after that edge, 
          // stays 1 for exactly one clock cycle, then returns to 0 and the module is idle again."
          // So in this cycle (cycle N+6), done=1. In next cycle, done=0 and we go back to IDLE?
          // But what if start is still high? 
          // "When done is 1... data holds the 4 received bits. data must not change after that until the next message"
          // This implies if a new start comes while done is 1, we might ignore it or reset?
          // Usually, if done=1 and new start comes, we should restart.
          // However, the sequence is: Sample 4 bits -> Done=1 (1 cycle) -> Idle.
          // If start is high during the "Done=1" cycle, does it trigger immediately?
          // Re-reading: "if start is 1 on a rising edge... a message begins".
          // If we are in state 6 (done=1), and start=1, should we go to state 1?
          // The spec says "data must not change after that until the next message".
          // This suggests we cannot accept new data immediately if we are holding old data.
          // But a "message" starts when start is 1. 
          // Let's assume standard behavior: Once done=1 for 1 cycle, we go to IDLE (state 0).
          // If start was high during the previous sampling cycles, it must have been cleared or handled.
          // If start remains high after the message, does it restart immediately?
          // "if start is 1 on a rising edge... a message begins". 
          // If we are in state 6, and start=1, technically a new message begins.
          // But we must hold current data until next message. 
          // So if start=1 now, we should transition to state 1 (start detected), but NOT sample yet?
          // Let's refine the flow:
          
          if (start) begin
            // New message starts immediately after the done cycle? 
            // Or does "next message" imply we wait until done becomes 0?
            // "data must not change... until the next message". 
            // If start=1, a new message begins. So data should stop being held? No, "holds the 4 received bits".
            // This implies the output is stable. If a new message starts, we are in the process of receiving it.
            // The constraint "data must not change... until the next message" applies to the period AFTER sampling.
            // So: Sample 4 -> Done=1 -> (Next Cycle) Idle. 
            // If start is high in the cycle where done becomes 0, we go to State 1.
            // What if start is high in State 6? 
            // If start is high, a message begins. But we are still in "Done" state from previous msg.
            // This creates ambiguity. Standard design: The "Done" pulse separates messages.
            // Sequence: Sample -> Pulse Done -> Reset/Idle.
            // If start is high during the "Pulse Done" cycle, it might be ignored or treated as part of the sequence.
            // Given "stays 1 for exactly one clock cycle, then returns to 0 and the module is idle again",
            // this implies a strict 1-cycle pulse regardless of input start during that cycle.
            // So in State 6: done=1, state stays 6 (or transitions to idle next).
            // Next cycle: done=0, state=0. Check start. If start=1, go to State 1.
            
            // Let's stick to the strict timing:
            // Cycle T: Sample last bit -> State becomes 6.
            // Cycle T+1: Done=1, State remains 6 (or transitions to idle logic).
            // Cycle T+2: Done=0, State=0. If start=1, go to State 1.
            
            // Correction on State 6 logic based on "returns to 0 and module is idle":
            // It implies the state machine forces a return to IDLE after the pulse.
            // So in State 6: done <= 1; state <= 0; (Force idle next cycle)
            // BUT, if start is high in State 6, does it restart? 
            // If we force state=0, then in the NEXT clock edge (T+2), if start was still 1, we go to State 1.
            // This satisfies "stays 1 for exactly one clock cycle".
            // And "module is idle again" -> State 0.
            // So: 
            //   If state==6: done=1; next_state=0; 
            //   Then in the calculation for next_state, if start is 1, we might go to 1?
            //   Wait, the case statement evaluates current state.
            //   If we are in state 6, we output done=1 and prepare for idle.
            //   The transition to State 1 happens when we evaluate State 0.
            
            // Let's restructure slightly to ensure "exactly one clock cycle".
            // State 5 (Sampling LSB) -> Next Cycle: State becomes "Done_Cycle".
            // State "Done_Cycle": done=1, next_state=0 (or check start).
            // If we go to 0 immediately, and start is still 1, the next cycle will see state 0 and start=1.
            
            // Let's use a specific state for the "Done Pulse".
          end
      endcase
      
      // Logic inside the always block needs to be sequential.
      // Re-writing the logic clearly:
      
      if (!rst_n) begin
        data   <= 4'd0;
        done   <= 0;
        state  <= 0;
      end else begin
        case (state)
          0: begin // IDLE
            if (start) begin
              state <= 1; // Detect start, do not sample bit yet.
            end else begin
              state <= 0;
            end
          end
          
          1: begin // Start Detected. Wait for first bit edge.
             // If start is still high, we are waiting. Once it goes low (or even if it stays high?), 
             // The spec says "The next 4 rising edges". 
             // Usually implies the edges following the start detection event.
             // If start remains 1, do we sample? "if start is 1 ... a message begins".
             // It doesn't say "only if start goes low". 
             // However, typical serial protocols: Start bit is active for one cycle or until next edge.
             // Given the ambiguity, the safest interpretation for "next 4 rising edges" after start=1:
             // The clock cycle where start=1 happened was Cycle N.
             // Cycle N+1 samples Bit 0.
             // So if we are in state 1 (entered because start=1 in prev cycle), 
             // we sample 'in' regardless of current 'start' value? 
             // OR do we only sample if start is NOT high? 
             // "if start is 1 on a rising edge... message begins".
             // If start stays 1, the message condition is continuously true.
             // But we need to sample 4 bits.
             // Let's assume standard behavior: Once start is detected, we enter capture mode.
             // We don't care about 'start' input anymore until done.
             if (state == 1) begin
               state <= 2; // Move to sampling MSB
             end
          end
          
          2: begin // Sample MSB
            data[3] <= in;
            state   <= 3;
          end
          
          3: begin // Sample Bit 1
            data[2] <= in;
            state   <= 4;
          end
          
          4: begin // Sample Bit 2
            data[1] <= in;
            state   <= 5;
          end
          
          5: begin // Sample LSB
            data[0] <= in;
            state   <= 6; // Enter Done Pulse State
          end
          
          6: begin // Done Pulse State
            done    <= 1;
            state   <= 0; // Force idle next cycle
          end
        endcase
      end
      
      // Update 'done' output based on current state logic derived above.
      // The case statement sets 'state' for the NEXT cycle. 
      // We need to set 'done' for CURRENT cycle based on current 'state'.
      
    end
  end

  // Re-evaluating the structure to avoid race conditions and ensure correct timing.
  // The previous single always block with non-blocking assignments for state is good,
  // but we need to make sure 'done' is assigned correctly in the same cycle.
  
endmodule
