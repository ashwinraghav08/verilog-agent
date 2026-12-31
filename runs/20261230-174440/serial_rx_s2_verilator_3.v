module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state; // 0: Idle, 1: Sampling MSB, 2: Sampling Bit 1, 3: Sampling Bit 2, 4: Sampling LSB

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state   <= 0;
      data    <= 4'b0000;
      // Note: 'done' is a wire, so it cannot be assigned here. It will be driven by the logic below.
    end
    else begin
      case (state)
        0: begin // Idle state
          if (start) begin
            state   <= 1;
            data    <= 4'b0000;
          end
        end
        1: begin // Sampling MSB
          data[3] <= in;
          state   <= 2;
        end
        2: begin // Sampling Bit 1
          data[2] <= in;
          state   <= 3;
        end
        3: begin // Sampling Bit 2
          data[1] <= in;
          state   <= 4;
        end
        4: begin // Sampling LSB (Last bit)
          data[0] <= in;
          state   <= 5; // Transition to a temporary state representing "done" is active next cycle, but we need it to be 1 for exactly one clock cycle after the 4th edge.
                         // Actually, let's refine the state machine logic:
                         // State 4 is when we are sampling the LSB.
                         // After the rising edge of clk that samples the LSB, we want done=1.
                         // So we transition to a "Done" state on the clock edge.
        end
        default: state <= 0;
      endcase
    end
  end

  // Redefine logic to handle the "done for exactly one cycle" requirement correctly.
  // We need an extra state or logic to indicate that data is ready.
  // Let's use states:
  // 0: Idle
  // 1: Sampled MSB (2 bits left) -> done=0
  // 2: Sampled Bit 1 (3 bits left) -> done=0
  // 3: Sampled Bit 2 (4 bits left, i.e., LSB about to be sampled next cycle? No.)
  
  // Let's restart the state definition for clarity:
  // State 0: Idle. If start=1, go to State 1 on next clock.
  // State 1: Sample MSB. On next clock, go to State 2.
  // State 2: Sample Bit 1. On next clock, go to State 3.
  // State 3: Sample Bit 2. On next clock, go to State 4 (LSB).
  // State 4: Sample LSB. On next clock, go to State 5 (Done state).
  
  // Wait, the requirement says: "done is 0 until the 4th bit is sampled, goes to 1 right after that edge".
  // So:
  // Cycle T: Start detected.
  // Cycle T+1: Sample Bit 3 (MSB). State moves to sampling state. done=0.
  // Cycle T+2: Sample Bit 2. done=0.
  // Cycle T+3: Sample Bit 1. done=0.
  // Cycle T+4: Sample Bit 0 (LSB). done=0.
  // Cycle T+5: After sampling LSB, done becomes 1. This is the "right after that edge".
  // Cycle T+6: done returns to 0.

  reg [2:0] state;
  // States:
  // 0: Idle
  // 1: Just sampled MSB (waiting for bit 2)
  // 2: Just sampled Bit 1 (waiting for bit 3) -> Wait, let's count carefully.
  
  // Let's map states to "bits remaining to sample" or "current step".
  // 0: Idle. On start edge, we are about to sample MSB? No, usually state captures the action done so far.
  
  // Revised Plan:
  // State 0: Idle. If start==1, next cycle go to State 1 (MSB just sampled).
  // But if we go to State 1 immediately after start, then 'in' is sampled on the *next* edge?
  // Standard shift reg behavior: 
  // Edge 1 (Start): Trigger capture.
  // Edge 2: Sample MSB.
  // Edge 3: Sample Bit 1.
  // Edge 4: Sample Bit 2.
  // Edge 5: Sample LSB. -> At this point, all 4 bits are in data.
  // Edge 6: done = 1.
  
  // Let's define states based on "How many bits have been sampled since start?"
  // 0: Idle (0 bits sampled). If start, next cycle -> State 1 (1 bit sampled? No, usually state 1 means "ready to sample MSB").
  
  // Correct Sequence:
  // 1. System in Idle (State 0). Start rises on clk edge. 
  //    Next clock cycle: We are in a state where we will sample the first bit? 
  //    Usually, the start signal prepares the machine. The sampling happens on subsequent edges.
  //    "While idle, if start is 1 on a rising edge of clk, a message begins."
  //    This implies: At T (clk rise), Start=1. Message starts.
  //    Does sampling happen at T+1? Yes.
  //    So: 
  //    T: Start detected. State becomes "Expecting MSB".
  //    T+1: Sample MSB. State becomes "Expecting Bit 2". done=0.
  //    T+2: Sample Bit 2. State becomes "Expecting Bit 3". done=0.
  //    T+3: Sample Bit 3. State becomes "Expecting LSB". done=0.
  //    T+4: Sample LSB. All bits collected. State becomes "Done Active" (done=1).
  //    T+5: Done deactivates (done=0). State becomes Idle.
  
  reg [2:0] s_reg; 
  // 0: Idle
  // 1: Expecting MSB (Start was seen previously) -> Sample MSB on this edge.
  // 2: Expecting Bit 2 -> Sample Bit 2 on this edge.
  // 3: Expecting Bit 3 -> Sample Bit 3 on this edge.
  // 4: Data complete, done should be 1. (Reached after sampling LSB).
  // Wait, if we sample LSB on the edge transitioning to state 4, then at state 4 (next cycle), done is 1.
  // Then from state 4, we go to Idle in one more cycle?
  
  // Let's trace:
  // Init: s_reg=0.
  // clk T, Start=1: s_reg <= 1. (Prepare for MSB).
  // clk T+1: s_reg=1. Sample 'in' into data[3]. s_reg <= 2. done = 0.
  // clk T+2: s_reg=2. Sample 'in' into data[2]. s_reg <= 3. done = 0.
  // clk T+3: s_reg=3. Sample 'in' into data[1]. s_reg <= 4. done = 0. (Wait, we have sampled 3 bits. Need 4th).
  // Correction: 
  // If s_reg=1 means "Next is MSB":
  //   Edge: Sample MSB. Next state: 2. (Bits sampled: 1)
  //   Edge: Sample Bit 1. Next state: 3. (Bits sampled: 2)
  //   Edge: Sample Bit 2. Next state: 4. (Bits sampled: 3)
  //   Edge: Sample LSB. Next state: 5 (Done). (Bits sampled: 4)
  
  // Let's try a simpler state encoding:
  // 0: Idle
  // 1: Waiting for MSB sample (Start triggered previously)
  // 2: MSB sampled, waiting for bit 2
  // 3: Bit 2 sampled, waiting for bit 3
  // 4: Bit 3 sampled, waiting for LSB
  // 5: LSB sampled, Data ready, done=1
  
  // Flow:
  // Idle(0) + Start -> Next state 1 (Prepare to sample MSB).
  // State 1 + clk -> Sample data[3], go to State 2.
  // State 2 + clk -> Sample data[2], go to State 3.
  // State 3 + clk -> Sample data[1], go to State 4.
  // State 4 + clk -> Sample data[0], go to State 5. (Data is full).
  // State 5 + clk -> Done=1 for this cycle, then go to Idle(0)? 
  // Requirement: "stays 1 for exactly one clock cycle".
  // So if we are in State 5, done=1. On next clock edge, we must reset done to 0 and return to idle.
  
  reg [2:0] state;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 0;
      data  <= 4'b0;
    end
    else begin
      case (state)
        0: begin // Idle
          if (start) begin
            state <= 1; // Trigger sequence, wait for first sampling edge
            data  <= 4'b0;
          end
        end
        1: begin // Expecting MSB sample
          data[3] <= in;
          state   <= 2;
        end
        2: begin // Expecting Bit 1 sample
          data[2] <= in;
          state   <= 3;
        end
        3: begin // Expecting Bit 2 sample
          data[1] <= in;
          state   <= 4;
        end
        4: begin // Expecting LSB sample
          data[0] <= in;
          state   <= 5; // All 4 bits sampled. Transition to done state.
        end
        5: begin // Done state (holds valid data)
          // On the next clock edge, we want done to go to 0 and return to idle?
          // The requirement says: "stays 1 for exactly one clock cycle".
          // This usually means: Cycle N (after last sample): done=1. Cycle N+1: done=0.
          // So in State 5, we are in the cycle where done=1.
          // On the next rising edge, we transition to Idle (State 0) and set done=0 implicitly.
          
          // However, if we transition from 4 to 5 on the clock edge that samples LSB:
          // At time T (edge): Sample LSB. State becomes 5.
          // At time T+1 (next cycle): We are in State 5. Done should be 1.
          // At time T+2 (next cycle): We take an edge from State 5. We go to State 0. Done should be 0.
          
          // Logic inside state 5:
          // Next state = 0.
          // But wait, if we are in state 5 during the current clock cycle, 'done' must be driven to 1.
          // And since this is a sequential block, 'done' is usually driven by combinational logic or an internal signal.
          
          // Let's add an explicit logic for 'done' outside or use a separate reg?
          // Since 'done' is a wire, we must drive it in a continuous assignment or case statement that doesn't assign to LHS in procedural block.
          // But the value of 'done' depends on the *current* state.
          // If current state is 5, done=1. Else done=0.
          
          state <= 0; // Return to idle
        end
        default: begin
          state   <= 0;
          data    <= 4'b0;
        end
      endcase
    end
  end

  assign done = (state == 5) ? 1'b1 : 1'b0;

endmodule
