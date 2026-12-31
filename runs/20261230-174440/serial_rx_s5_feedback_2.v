module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data <= 4'd0;
      done <= 1'b0;
    end else begin
      if (start) begin
        // Start of a new message: reset data, prepare to shift.
        // We will capture the first bit on the *next* clock edge after start is detected.
        data <= 4'd0; 
      end
      
      // Shift logic happens on every clock cycle regardless of state, 
      // but we only care about shifting when we have started and haven't finished.
      // However, to meet the "done pulses for exactly one cycle" requirement, 
      // we need to track how many bits we have shifted.
      
      if (start) begin
        // On the clock edge where start is detected:
        // - If it's the first bit of a new message, we load 'in' into data[3] and set a counter.
        // But wait, the spec says "next 4 rising edges each sample one bit".
        // This implies the sampling happens on subsequent clocks after the start edge.
        
        // Let's use a state machine approach for clarity within the process block.
        // States: IDLE, SHIFTING (1st), SHIFTING (2nd), SHIFTING (3rd), DONE_PULSE, IDLE_WAIT
      end
      
      // Re-evaluating logic flow without complex states inside always block to avoid combinatorial loops or errors:
      // We need to detect the start edge and then count 4 clocks.
      
      if (!start) begin
        // If start is low, we are either idle or shifting.
        // If we were in a previous "DONE" state, we should be back to IDLE logic.
        // Actually, let's implement the counter logic directly.
        
        if (done && start) begin
          // This case shouldn't happen if done=1 implies last bit just sampled and we are entering pulse state?
          // Let's refine: 
          // Cycle 0: Start detected (start=1). data is cleared. 
          // Cycle 1: Sample bit 1.
          // Cycle 2: Sample bit 2.
          // Cycle 3: Sample bit 3.
          // Cycle 4: Sample bit 4. -> data complete. done becomes 1 next cycle?
          // Spec: "done is 0 until the 4th bit is sampled, goes to 1 right after that edge".
          // So if we sample bit 4 at time T, done=1 at time T+1 (next clock).
        end
      end
      
      // Correct Logic Implementation:
      // Use a state machine with explicit states for the "done" pulse.
      
      // Since I cannot change the interface to add internal regs, I must manage 'done' carefully.
      // But 'done' is a wire output. It can be driven by an assign statement or logic outside an always block, 
      // OR if it were a reg. Since it's a wire, I cannot assign `<=` inside the always block.
      // Therefore, the FSM state must drive 'done' via an assign statement or logic derived from internal states,
      // OR I must restructure so that the condition for 'done' is combinational based on internal registers.
      
      // Strategy: 
      // 1. Internal register `state` (2 bits).
      // 2. Assign `done` based on `state`.
      // States: 
      //   00: IDLE
      //   01: SHIFTING (capturing bits)
      //   10: DONE_PULSE (pulse high for one cycle)
      
      reg [1:0] state;
      
      always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
          state <= 2'b00;
        else begin
          case (state)
            2'b00: // IDLE
              if (start)
                state <= 2'b01; // Move to shifting on start edge
            
            2'b01: // SHIFTING
              data <= {in, data[3:1]}; // Shift in new bit at MSB
              if (state == 2'b01 && /* logic to detect end of shift */ 1) begin
                 // We need to know when we have shifted 4 bits.
                 // Since we shift every clock in state 01, we can use a counter or check transition.
                 // But simpler: detect the 4th bit capture.
                 // How? 
                 // Let's assume state 01 runs for exactly 4 clocks? No, start can be sporadic.
                 // We need to count 4 bits.
                 
                 // Revised Plan with Counter inside always block (since counter is reg):
                 // But 'done' is wire. So `done` must be assigned outside or derived from state.
                 // If I define `state`, I can do: assign done = (state == DONE_STATE);
              end
              
              // Let's use a 3-state machine with explicit counting logic inside the always block for state transition,
              // and assign `done` combinatorially based on the current state.
              // Wait, if I change state, `done` changes immediately? 
              // If state goes to DONE_PULSE at T, then done=1 at T+1 (next clk eval).
              // The requirement: "goes to 1 right after that edge".
              // Edge: Sampling 4th bit. Let's say this happens at clock N.
              // At clock N, we sample the bit. 
              // Then at clock N+1, done should be 1.
              // So if sampling happens in state SHIFTING, and it's the 4th bit, we transition to DONE_PULSE.
              // In cycle N (sampling 4th), state is still SHIFTING (or transitions). 
              // If we transition TO DONE_PULSE on clock N, then at clock N+1, state is DONE_PULSE, so done=1.
              // This matches "goes to 1 right after that edge".
              
              if (bit_count == 3) begin
                // We have captured 3 bits previously. This is the 4th bit capture.
                data <= {in, data[3:1]}; // Capture 4th bit
                state <= 2'b10; // Transition to DONE pulse state for next clock
              end else if (bit_count == 4) begin
                // This shouldn't happen in this logic flow if we reset after 4.
              end
            end
            
            2'b10: // DONE_PULSE
              done <= 1'b1; // This is for wire assignment? No, 'done' is output reg in module def? 
                             // Ah, the user prompt says: `output wire       done`.
                             // I cannot assign to `done` inside an always block if it is a wire.
                             // The previous code had `output reg [3:0] data` but `output wire done`.
                             // So I must drive `done` with an `assign` statement or logic outside the always block,
                             // OR change `done` to reg? 
                             // Constraint: "Keep the same interface". Interface says `output wire done`.
                             // Therefore, `done` MUST be driven by an `assign` statement.
                             
                state <= 2'b00; // Go back to IDLE
              end
              
            default:
              state <= 2'b00;
          endcase
        end
      end
      
      // I need a counter for bits shifted.
      reg [1:0] bit_count;
      
      always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
          bit_count <= 2'b00;
        else if (state == 2'b01)
          bit_count <= bit_count + 1'b1;
        else
          bit_count <= 2'b00;
      end
      
      // Assign done based on state
      assign done = (state == 2'b10);

    end
  end

endmodule
