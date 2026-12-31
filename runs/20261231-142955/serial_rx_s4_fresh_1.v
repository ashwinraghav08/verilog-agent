module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state;
  
  // State encoding: 
  // 1'b1 = Idle (waiting for start)
  // 1'b2 = Start detected, waiting for bit 0 (MSB)
  // 1'b3 = Sampling bit 1
  // 1'b4 = Sampling bit 2
  // 1'b5 = Sampling bit 3 (LSB) -> Transition to done
  // Actually, let's simplify with a counter approach since the sequence is fixed.
  
  reg [1:0] state;
  // State encoding:
  // 2'b00 = IDLE (waiting for start)
  // 2'b01 = STARTED (start was high on rising edge, now waiting for bit 0)
  // 2'b10 = BIT_0 (Sampled MSB)
  // 2'b11 = BIT_1 (Sampled Bit 1)
  
  // Revised State Machine for clarity:
  // IDLE: wait for start=1 on clk edge. If so, go to STARTED.
  // STARTED: wait one clock cycle, then sample in as MSB. Then go to BIT0.
  // Wait, the requirement says: "While idle, if start is 1 on a rising edge of clk, a message begins."
  // This implies we detect the start signal on the rising edge.
  
  reg [2:0] count; // 0: Idle, 1: Start detected/MSB sampling, 2: Bit1, 3: Bit2, 4: Bit3
  
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 3'b000; // Reset to IDLE
      data  <= 4'b0000;
      done  <= 1'b0;
    end else begin
      if (state == 3'b000) begin
        // Idle state
        if (start == 1'b1) begin
          state <= 3'b001; // Start detected, prepare to sample next bit as MSB immediately after this edge? 
                             // Re-reading: "next 4 rising edges each sample one bit".
                             // Usually means: Edge N detects start. Edges N+1, N+2, N+3, N+4 sample the bits.
          state <= 3'b001;
        end else begin
          state <= 3'b000;
        end
      end else if (state == 3'b001) begin
        // This was the edge that detected start. Now we are in the cycle to sample the first bit (MSB).
        // Actually, let's align with standard FSM:
        // State 0: Idle
        // State 1: Start pulse captured. Next clock edge samples MSB.
        // But the prompt says "if start is 1 on a rising edge... next 4 rising edges each sample".
        // This implies:
        // T=0 (clk rises): start=1 detected.
        // T=1 (next clk rise): Sample bit 0 (MSB).
        // T=2: Sample bit 1.
        // T=3: Sample bit 2.
        // T=4: Sample bit 3 (LSB).
        
        // Let's use a state machine with states representing the stage.
        // S0: Idle
        // S1: Start detected, ready to sample MSB on next clock edge? 
        // No, "next 4 rising edges each sample". 
        // Interpretation A: The start edge itself doesn't sample data. The *subsequent* 4 edges do.
        // So: 
        // clk_rise (start=1) -> State = START_WAITING_FOR_BIT0
        // clk_rise -> Sample MSB, State = WAITING_FOR_BIT1
        // ...
        
        // Let's implement a counter based approach within the state machine logic.
        // States:
        // 2'b00: IDLE
        // 2'b01: STARTED (We saw start=1 on this edge). We need to wait for the NEXT edge to sample MSB.
        // 2'b10: SAMPLED_MS (Just sampled MSB). Need to wait for next edge to sample next bit.
        // 2'b11: SAMPLED_BIT1
        // Wait, simpler:
        // State 0: Idle. If start==1 on rising edge -> Go to State 1.
        // State 1: This is the clock cycle *after* start detection? 
        // Let's trace carefully: "if start is 1 on a rising edge... next 4 rising edges each sample".
        // Time t0 (clk rise): start=1. Action: Enter state where we will sample MSB at t1.
        // Time t1 (clk rise): Sample in as MSB.
        // Time t2 (clk rise): Sample in as Bit 1.
        // Time t3 (clk rise): Sample in as Bit 2.
        // Time t4 (clk rise): Sample in as Bit 3. At this point, done becomes 1.
        
        // Let's define states:
        // 0: IDLE
        // 1: STARTED (Start was high on previous edge, now waiting for MSB sample)
        // 2: BIT_0_SAMPLED (MSB sampled, waiting for Bit 1)
        // 3: BIT_1_SAMPLED (Bit 1 sampled, waiting for Bit 2)
        // 4: DONE_STATE (All bits sampled. Set done=1. Will reset to IDLE next edge).
        
        case (state)
          2'b00: // IDLE
            if (start == 1'b1) begin
              state <= 2'b01; // Transition to STARTED
            end else begin
              state <= 2'b00;
            end
            
          2'b01: // STARTED. Next edge will sample MSB.
            state <= 2'b10;
            
          2'b10: // Just finished sampling MSB? No, this state exists before sampling MSB? 
                  // Let's redefine states to match the "Next 4 edges" logic precisely.
                  // State 0: Idle.
                  // On clk rise, if start=1 -> Go to State 1.
                  // State 1: Current edge samples MSB. Next state -> State 2.
                  // State 2: Current edge samples Bit 1. Next state -> State 3.
                  // State 3: Current edge samples Bit 2. Next state -> State 4.
                  // State 4: Current edge samples Bit 3 (LSB). Set done=1. Next state -> Idle? 
                  // But done must stay 1 for exactly one cycle. So at the rising edge that samples LSB, we set done=1.
                  // And we need to ensure data holds until next message.
                  
                  // Let's try a 3-bit counter approach or explicit states. Explicit states are safer.
                  // State definitions:
                  // S_IDLE: Wait for start.
                  // S_START: Start detected on this edge. Next edge samples MSB.
                  // S_MSB: Sampling MSB.
                  // S_B1 : Sampling Bit 1.
                  // S_B2 : Sampling Bit 2.
                  // S_LSB: Sampling LSB. This is where done becomes 1.
                  
                  // Logic check: "if start is 1 on a rising edge... next 4 rising edges each sample".
                  // Edge 0: Start detected. (State changes from IDLE to START)
                  // Edge 1: Sample MSB. (State START -> MSB). Data[3] = in.
                  // Edge 2: Sample Bit 1. (State MSB -> B1). Data[2] = in.
                  // Edge 3: Sample Bit 2. (State B1 -> B2). Data[1] = in.
                  // Edge 4: Sample LSB. (State B2 -> LSB). Data[0] = in. Set done=1.
                  
                  // So we need states to track progress.
                  // Let's use a state variable 'stage'.
                  // 0: IDLE
                  // 1: STARTED (Waiting for MSB sample)
                  // 2: MSB_SAMPLED (Moving to Bit 1)
                  // 3: BIT1_SAMPLED (Moving to Bit 2)
                  // 4: BIT2_SAMPLED (Moving to LSB)
                  // Note: We can combine the sampling and state transition.
                  
                  // Implementation Plan:
                  // In the combinational logic or sequential logic? Sequential is better for FSM.
                  
                  // Let's restart the state definition to be minimal and clear.
                  // State 0: IDLE.
                  // On posedge clk:
                  //   If rst_n: -> 0, data=0, done=0.
                  //   Else if state==0:
                  //     If start: -> State 1 (Start detected).
                  //     Else: -> State 0.
                  //   Else (State 1): This means we detected start on PREVIOUS edge? 
                  //   Wait, if "next 4 rising edges" sample, then the edge that sees 'start' is NOT a sampling edge.
                  //   So:
                  //   T=0 (clk rise): start=1. We are in State IDLE. Transition to State START_WAITING_BIT0.
                  //   T=1 (clk rise): We are in State START_WAITING_BIT0. Action: Sample MSB. Transition to State BIT1_WAITING.
                  //   T=2 (clk rise): State BIT1_WAITING. Action: Sample Bit 1. Transition to State BIT2_WAITING.
                  //   T=3 (clk rise): State BIT2_WAITING. Action: Sample Bit 2. Transition to State LSB_WAITING.
                  //   T=4 (clk rise): State LSB_WAITING. Action: Sample LSB. Set done=1. Transition to State IDLE? 
                  //      But we need done to stay 1 for one cycle. So at T=4, done becomes 1. 
                  //      At T=5 (next clk rise), done goes back to 0.
                  
                  // Let's formalize the states:
                  // 2'b00: IDLE
                  // 2'b01: STARTED (Detected start on prev edge, now about to sample MSB)
                  // 2'b10: MSB_DONE (Sampled MSB, about to sample Bit 1)
                  // 2'b11: BIT1_DONE (Sampled Bit 1, about to sample Bit 2)
                  // Wait, this logic is getting circular. Let's just count steps.
                  
                  // State 0: Idle.
                  // State 1: Start detected. Next clock edge samples MSB.
                  // State 2: Just sampled MSB. Next clock edge samples Bit 1.
                  // State 3: Just sampled Bit 1. Next clock edge samples Bit 2.
                  // State 4: Just sampled Bit 2. Next clock edge samples LSB.
                  // 
                  // Transitions:
                  // From State 0: If start==1 -> Next State = 1. Else -> 0.
                  // From State 1: Sample MSB (data[3] <= in). Next State = 2.
                  // From State 2: Sample Bit 1 (data[2] <= in). Next State = 3.
                  // From State 3: Sample Bit 2 (data[1] <= in). Next State = 4.
                  // From State 4: Sample LSB (data[0] <= in). Set done=1. Next State = 0? 
                  //    Wait, if we go to State 0 immediately, done will be set to 0 at the next clock edge logic evaluation?
                  //    Yes, if state is reset to 0, the logic for 'done' based on state will turn it off.
                  //    But we need done to be 1 for exactly ONE cycle (the cycle where LSB was sampled).
                  //    So at the rising edge that samples LSB (State 4 transition):
                  //      1. Update data[0].
                  //      2. Set done = 1.
                  //      3. Transition to State 0.
                  //    At the NEXT rising edge (from State 0):
                  //      1. state is 0.
                  //      2. Check start. If not started, done remains what? 
                  //         We must force done=0 if state is 0.
                  
                  // This works perfectly.
                  
                  next_state = state;
                  data_next = data;
                  done_next = 1'b0;

                  if (state == 2'b00) begin // IDLE
                    if (start == 1'b1)
                      next_state = 2'b01;
                    else
                      next_state = 2'b00;
                  end 
                  else if (state == 2'b01) begin // STARTED -> Sample MSB
                    data_next[3] = in;
                    next_state = 2'b10;
                  end 
                  else if (state == 2'b10) begin // MSB Done -> Sample Bit 1
                    data_next[2] = in;
                    next_state = 2'b11;
                  end 
                  else if (state == 2'b11) begin // Bit 1 Done -> Sample Bit 2
                    data_next[1] = in;
                    next_state = 2'b00; // Wait, need to handle LSB separately.
                  end 
                  // Let's re-verify the count. 
                  // 0: Idle
                  // 1: Start detected. (Next edge samples MSB)
                  // 2: Sampled MSB. (Next edge samples Bit 1)
                  // 3: Sampled Bit 1. (Next edge samples Bit 2)
                  // 4: Sampled Bit 2. (Next edge samples LSB)
                  
                  // If I use 0, 1, 2, 3, 4 as states:
                  // State 0: Idle.
                  // State 1: Start detected. Next edge samples MSB.
                  // State 2: Sampled MSB. Next edge samples Bit 1.
                  // State 3: Sampled Bit 1. Next edge samples Bit 2.
                  // State 4: Sampled Bit 2. Next edge samples LSB.
                  
                  // Logic:
                  // If state == 0 and start==1 -> next_state = 1.
                  // If state == 1 -> sample MSB (data[3]), next_state = 2.
                  // If state == 2 -> sample Bit 1 (data[2]), next_state = 3.
                  // If state == 3 -> sample Bit 2 (data[1]), next_state = 4.
                  // If state == 4 -> sample LSB (data[0]), done=1, next_state = 0.
                  
                  case (state)
                    3'b000: if (start) next_state = 3'b001; else next_state = 3'b000;
                    3'b001: data_next[3] = in; next_state = 3'b010; // MSB sampled
                    3'b010: data_next[2] = in; next_state = 3'b011; // Bit 1 sampled
                    3'b011: data_next[1] = in; next_state = 3'b100; // Bit 2 sampled
                    3'b100: 
                          data_next[0] = in;
                          done_next = 1'b1;
                          next_state = 3'b000; // Reset to IDLE for next message
                  endcase
                  
                  if (state == 3'b000) begin // Ensure done is 0 in idle state
                     done_next = 1'b0;
                  end
                  
                data <= data_next;
                state <= next_state;
                done <= done_next;
              end
            
          // Let's rewrite the logic cleanly inside the always block.
        endcase
        
      end
    end
  end

endmodule
