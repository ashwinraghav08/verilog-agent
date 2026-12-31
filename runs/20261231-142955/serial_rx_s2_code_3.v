```verilog
module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg        data [3:0],
  output wire       done
);

  // State encoding:
  // 2'b00 : IDLE
  // 2'b01 : WAIT_START (start detected)
  // 2'b10 : SHIFT_0 (sample MSB, bit 3)
  // 2'b11 : SHIFT_1 (sample bit 2)
  // Note: We need to hold state for the clock cycle where we capture the bit
  // and transition to done state.

  reg [1:0] state;
  reg       done_int;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state   <= 2'b00;
      data    <= 4'b0;
      done_int<= 0;
    end else begin
      case (state)
        2'b00: // IDLE
          if (start == 1'b1)
            state <= 2'b01; // Go to wait state for next cycle
          else
            state <= 2'b00;
          
        2'b01: // Wait start high, prepare to shift
          state   <= 2'b10; // Shift MSB on next edge
        
        2'b10: // Sample MSB (bit 3)
          data[3] <= in;
          state   <= 2'b11; // Shift bit 2
        
        2'b11: // Sample bit 2
          data[2] <= in;
          state   <= 2'b00; // Finish. Set done next cycle? 
          // Requirement: "done is 0 until the 4th bit is sampled, goes to 1 right after that edge"
          // The sampling happens on this rising edge. So done must be set NOW for the *next* cycle's visibility?
          // Re-reading: "goes to 1 right after that edge". Usually means in the next clock cycle's value.
          // But wait, if we set done=1 now, it stays 1 until next reset or start?
          // Let's trace timing carefully.
          // Clock Edge N: Sample LSB. data[0] updated.
          // Requirement: "done goes to 1 right after that edge".
          // This implies at time T+1 (next clock cycle), done is 1.
          // And "stays 1 for exactly one clock cycle". So at time T+2, done is 0.
          // Therefore, we must set a flag in state 2'b10 to trigger done=1 in the next cycle,
          // and clear it in the cycle after that.
          
          // Let's refine the state machine logic:
          // State 00: Idle
          // State 01: Start detected (start was high on prev edge). On this edge, we sample bit 3? 
          // No, "while idle, if start is 1 on a rising edge... message begins".
          // Usually means:
          // T0: start=1, clk rises. Message begins. Next edges sample bits.
          // If we sample at the SAME edge as start detection, then:
          // Edge N (start detected): Sample Bit 3? Or wait one cycle?
          // Standard UART framing often has start bit immediately following detection or separated.
          // "The next 4 rising edges each sample one bit". This implies a delay or that the start edge itself isn't a sample edge for data, 
          // OR the start edge triggers the sequence and the "next" edges are N+1, N+2, N+3, N+4.
          
          // Let's assume standard behavior:
          // Edge N (start=1): Transition to state where we will sample next cycle? 
          // Or does the start edge count as one of the 4? No, "message begins". Start is frame delimeter.
          // So:
          // Clock Edge N: start=1. We enter "Ready to Shift" state.
          // Clock Edge N+1: Sample Bit 3 (MSB).
          // Clock Edge N+2: Sample Bit 2.
          // Clock Edge N+3: Sample Bit 1.
          // Clock Edge N+4: Sample Bit 0 (LSB). -> This is the 4th bit.
          // Requirement: "done goes to 1 right after that edge". 
          // If sampling happens on Edge N+4, done should be 1 on Edge N+5?
          // Or does "right after" mean immediately in the same cycle's logic result which appears next cycle?
          // Yes, synchronous output. So if action happens on rising edge, output changes at that instant for simulation but registers to next cycle.
          // "stays 1 for exactly one clock cycle": 
          // Cycle N+5: done=1.
          // Cycle N+6: done=0.
          
          // Let's adjust state machine to match this timing precisely.
        endcase
    end
  end

  // Wait, the above case statement inside always block was incomplete in thought process.
  // Let's rewrite the logic cleanly.

  reg [1:0] state;
  
  // States:
  // 00: IDLE (waiting for start)
  // 01: START_DETECTED (start was high on previous edge, prepare to sample MSB next cycle)
  // 10: SHIFT_MSB (Sample Bit 3)
  // 11: SHIFT_BIT2 (Sample Bit 2)
  // Note: We need to handle the "4th bit" logic and the done pulse.

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 2'b00;
      data  <= 4'b0;
      done  <= 0;
    end else begin
      case (state)
        2'b00: // IDLE
          if (start == 1'b1)
            state <= 2'b01; // Move to start-detected state on this edge
          else
            state <= 2'b00;
        
        2'b01: // Start detected. Next cycle will sample MSB.
          // Wait, if we move to 01 on the edge where start=1, 
          // then on the NEXT edge (which is the first of "next 4 edges"?), we sample MSB.
          // The prompt says: "if start is 1 on a rising edge... The next 4 rising edges each sample one bit".
          // This implies:
          // Edge N (start=1): State becomes 'Start Detected'.
          // Edge N+1 (1st of next 4): Sample MSB.
          // Edge N+2 (2nd of next 4): Sample Bit 2.
          // Edge N+3 (3rd of next 4): Sample Bit 1.
          // Edge N+4 (4th of next 4): Sample LSB.
          
          // So in State 01 (on Edge N+1), we sample MSB and move to state 10?
          // Let's define states by action:
          // 00: Idle
          // 01: Shift_MSB (Sample Bit 3)
          // 10: Shift_Bit2 (Sample Bit 2)
          // 11: Shift_Bit1 (Sample Bit 1) - Wait, we need 4 bits.
          // Let's use 2 bits for states representing "how many bits left to receive" or "current bit index".
          
          // Revised Plan:
          // State 00: Idle. If start==1 -> Go to State 01 (Next cycle samples MSB).
          // State 01: Sample Bit 3 (MSB). Go to State 10.
          // State 10: Sample Bit 2. Go to State 11.
          // State 11: Sample Bit 1. Go to State 00? No, we need to sample LSB (4th bit) first.
          
          // Let's count bits: MSB(3), Bit(2), Bit(1), LSB(0). Total 4.
          // Sequence:
          // Edge A: Start=1. Transition to "Ready for MSB".
          // Edge B: Sample MSB. Transition to "Ready for Bit 2".
          // Edge C: Sample Bit 2. Transition to "Ready for Bit 1".
          // Edge D: Sample Bit 1. Transition to "Ready for LSB".
          // Edge E: Sample LSB (4th bit). 
          // Requirement: done goes to 1 right after Edge E. Stays 1 for one cycle (Edge F), then 0.
          
          // So we need a state that holds the "done flag" active for one cycle.
          // Let's add a 'DONE' state or integrate it.
          
          // State Encoding:
          // 2'b00: IDLE
          // 2'b01: SHIFT_MSB (Sample bit 3)
          // 2'b10: SHIFT_BIT2 (Sample bit 2)
          // 2'b11: SHIFT_LSB (Sample bit 0) AND trigger done for next cycle?
          // If we are in state 11 on Edge E, we sample LSB. Then we need to set done=1.
          // But done must stay 1 for exactly one cycle. So on Edge F, done should be 0.
          // This implies we cannot simply set `done <= 1` inside the block for state 11 because it would hold until reset or next transition if not managed carefully.
          // Actually, `assign done = (state == DONE_STATE);` is safer if we have a specific state.
          // Or use a separate register for done logic.
          
          // Let's try:
          // State 00: Idle. On start=1 -> go to 01.
          // State 01: Sample MSB. Go to 10.
          // State 10: Sample Bit 2. Go to 11.
          // State 11: Sample LSB (4th bit). Set done=1 for next cycle? 
          // If we go back to 00, how do we keep `done` high for one extra cycle?
          // We need a transient state or a counter.
          
          // Better approach with 2 bits isn't enough if we need a "pulse" state distinct from idle.
          // Unless the pulse is generated by a specific condition and cleared immediately?
          // No, "stays 1 for exactly one clock cycle".
          // If State 11 transitions to State 00 on the next edge, `done` must be forced to 0 in that transition?
          // If we set `done <= 1` in state 11, and `state <= 00`, then on the next edge (in state 00), `done` must be cleared.
          // So:
          // State 11 (Current Cycle): Sample LSB. Set done=1. Next State = 00? 
          // But if Next State is 00, and in State 00 logic we have `if (!done) ...`, that works.
          // Wait, the state register updates on the edge. The output `done` depends on current state or a separate signal.
          
          // Let's use a dedicated state for "Pulse Done".
          // States:
          // 00: IDLE
          // 01: SHIFT_MSB (Sample bit 3)
          // 10: SHIFT_BIT2 (Sample bit 2)
          // 11: SHIFT_LSB (Sample bit 0) -> Transition to 00? 
          // If we transition to 00 immediately, how is `done` kept high for one cycle?
          // Solution: The state machine stays in a state that asserts done for one cycle.
          // But we need to shift bits.
          
          // Let's re-evaluate the sequence timing:
          // T=0: Edge N. start=1. (Idle->StartDetected). 
          // T=1: Edge N+1. Sample MSB. 
          // T=2: Edge N+2. Sample Bit 2.
          // T=3: Edge N+3. Sample Bit 1.
          // T=4: Edge N+4. Sample LSB (4th bit). 
          // Requirement: done goes to 1 right after Edge N+4.
          // So at T=5 (Edge N+5), done=1.
          // Requirement: stays 1 for exactly one clock cycle.
          // So at T=6 (Edge N+6), done=0.
          
          // Logic flow:
          // On Edge N+4 (sampling LSB): 
          //   data[0] = in;
          //   Set a flag `temp_done = 1`.
          //   Next state must be such that `temp_done` is cleared or we are in a state where done=0.
          // If we go to IDLE (00) on the next edge, and IDLE logic sets done=0, then:
          // Cycle N+4 (State X): Sample LSB. Set temp_done=1. Next State = 00? 
          // No, if we set temp_done inside the block for State X, it is latched. 
          // If next state is 00, in the next cycle (N+5), the logic for state 00 runs.
          // If state 00 logic sets done=0, then at T=5, done=0. This violates "stays 1 for exactly one cycle".
          // We need done to be 1 at T=5.
          
          // Correct flow:
          // State S3 (on Edge N+4): Sample LSB. Set done=1. Next State = S_pulse? 
          // If S_pulse is a unique state, then on next edge (N+5), we are in S_pulse, and done logic for S_pulse is 1.
          // On edge N+6, we transition from S_pulse to IDLE (00). In IDLE, done=0.
          // This works!
          
          // So we need 5 states?
          // 00: IDLE
          // 01: Shift_MSB (Bit 3)
          // 10: Shift_Bit2 (Bit 2)
          // 11: Shift_Bit1 (Bit 1) -> Wait, I missed a state in my previous manual trace.
          // Let's list the bits again: MSB(3), Bit(2), Bit(1), LSB(0). That is 4 bits.
          // Sequence of sampling edges:
          // Edge A: Sample Bit 3.
          // Edge B: Sample Bit 2.
          // Edge C: Sample Bit 1.
          // Edge D: Sample Bit 0 (LSB).
          
          // Transitions:
          // Idle -> (on start) -> Ready_Sample_3? 
          // If "next 4 rising edges" samples them, and we detect start on Edge N.
          // Edge N+1 samples Bit 3.
          // Edge N+2 samples Bit 2.
          // Edge N+3 samples Bit 1.
          // Edge N+4 samples Bit 0.
          
          // States needed:
          // S_IDLE: Waiting for start.
          // S_SAMPLE3: Sampling MSB.
          // S_SAMPLE2: Sampling Bit 2.
          // S_SAMPLE1: Sampling Bit 1.
          // S_SAMPLE0: Sampling LSB. (After this, done must pulse).
          
          // Let's map to 2 bits if possible? 
          // 00: Idle
          // 01: Sample 3
          // 10: Sample 2
          // 11: Sample 1 ?? No, we need 4 steps.
          // 00 -> 01 -> 10 -> 11 -> (Something that pulses done).
          // If we have only 2 bits, we have 4 states. 
          // State 00: Idle.
          // State 01: Sample Bit 3. Next -> 10.
          // State 10: Sample Bit 2. Next -> 11.
          // State 11: Sample Bit 1? Then where is Bit 0? 
          // We need to sample 4 bits. 
          // Maybe:
          // 00: Idle
          // 01: Sample Bit 3
          // 10: Sample Bit 2
          // 11: Sample Bit 1 AND prepare done? 
          // If we are in state 11, we sample Bit 1. Then we need to go to a state that samples Bit 0.
          // But if we wrap around (11 -> 00), we lose the ability to distinguish "Sample Bit 0" from "Idle".
          
          // Let's use 3 states or just extend to 3 bits for safety, or carefully map 2 bits.
          // Actually, can we do it in 2 bits?
          // 00: Idle
          // 01: Sample Bit 3 -> Next 10
          // 10: Sample Bit 2 -> Next 11
          // 11: Sample Bit 1 AND Sample Bit 0? No, one edge per bit.
          // So we need a 5th state or reuse states differently.
          // How about:
          // 00: Idle
          // 01: Sample Bit 3 -> Next 10
          // 10: Sample Bit 2 -> Next 11
          // 11: Sample Bit 1 -> Next ??? 
          // If we use state 11 to sample Bit 1, we still have Bit 0 to go.
          // We need a state for "Sample Bit 0" OR combine logic.
          
          // Let's try this mapping:
