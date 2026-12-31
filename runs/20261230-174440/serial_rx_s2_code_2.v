module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [3:0] shift_count;
  reg [3:0] temp_data;
  reg        done_reg;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      shift_count <= 4'd0;
      data        <= 4'b0;
      done_reg    <= 0;
      temp_data   <= 4'b0;
    end
    else begin
      // Shift logic: MSB first means we shift right and load new bit into LSB, 
      // or shift left and load new bit into MSB. 
      // Requirement: "next 4 rising edges each sample one bit from in, most significant bit first".
      // If in[0] is the incoming serial stream, the first sampled bit becomes data[3].
      
      if (shift_count < 4) begin
        if (shift_count === 4'd0) begin // Just finished sampling MSB (bit 3), next is bit 2
          temp_data <= {in, temp_data[3:1]}; 
          shift_count <= 4'd1;
        end else if (shift_count === 4'd1) begin // Next is bit 1
          temp_data <= {in, temp_data[3:2]};
          shift_count <= 4'd2;
        end else if (shift_count === 4'd2) begin // Next is bit 0
          temp_data <= {in, temp_data[3:3]}; // Shift in last bit
          shift_count <= 4'd3;
        end else begin 
          // This logic path handles the transition after the 4th sample (LSB)
          // Actually, let's re-evaluate the state machine for clarity.
          // Let's use a simpler counter-based approach where we count up to 4 samples.
        end
      end
    end
  end

  // Corrected State Machine Approach
  
  reg [3:0] state; 
  // State encoding:
  // 0: Idle (waiting for start)
  // 1: Sampled MSB (data[3])
  // 2: Sampled bit 2 (data[2])
  // 3: Sampled bit 1 (data[1])
  // 4: Sampled LSB (data[0]) -> End of transmission, prepare done

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state   <= 0;
      data    <= 4'b0;
      done    <= 0;
    end
    else begin
      case (state)
        0: begin // Idle
          if (start) begin
            state   <= 1;
            data    <= 4'b0; // Clear data, will be overwritten immediately or in sequence
            done    <= 0;
          end
        end
        1: begin // Sample MSB (in -> data[3])
          data[3] <= in;
          state   <= 2;
        end
        2: begin // Sample bit 2 (in -> data[2])
          data[2] <= in;
          state   <= 3;
        end
        3: begin // Sample bit 1 (in -> data[1])
          data[1] <= in;
          state   <= 4;
        end
        4: begin // Sample LSB (in -> data[0])
          data[0] <= in;
          state   <= 0; // Return to idle for next message
          
          // Logic for 'done' signal timing:
          // "done is 0 until the 4th bit is sampled, goes to 1 right after that edge"
          // The transition happens on the clock edge where the 4th bit was sampled.
          // So if we are coming from state 3 (after sampling 3rd bit) and moving to 4,
          // at the rising edge of this clock, data[0] gets updated AND done becomes 1.
          // However, the requirement says "stays 1 for exactly one clock cycle".
          // This implies done is generated on the same clock edge as the last sample, 
          // but since it's a combinational output driven by logic or registered?
          // The interface defines `done` as `output wire`. It is not a reg.
          // To make it pulse for 1 cycle, we need to set it in the sequential block and let it go high,
          // but then reset it on the *next* clock edge.
          
          // Let's restructure: 
          // On the clock edge where the 4th bit is sampled (transition 3->4):
          //   - Update data[0]
          //   - Set done = 1 (combinational output based on current state or next state logic?)
          // If `done` is a wire, we can't hold it high indefinitely in the `always @(posedge clk)` block unless we set it to 1 and then let combinational logic or another process clear it.
          // Standard way for pulse: Set it to 1 on the edge that finishes the transfer. 
          // But since it must return to 0 after one cycle, we need to detect when *not* in the finished state.
          
          // Revised Strategy for 'done' wire:
          // We can calculate `done` as a combinatorial output based on the current state being "Just Finished" OR use a flip-flop logic where we set a flag.
          // Since `done` is a wire, let's define it combinatorially: 
          // done = 1 if (state == 4) ? No, because state goes back to 0 on the same edge.
          // If we change state from 3 to 4 in the process block, at the end of that cycle state is 4.
          // So `done` can be `(state == 4)`.
          // But wait, if state becomes 0 immediately after sampling the last bit (as per my logic above), then we miss the pulse.
          
          // Let's refine the state machine:
          // State 0: Idle
          // State 1: After 1st sample (MSB)
          // State 2: After 2nd sample
          // State 3: After 3rd sample
          // State 4: After 4th sample (LSB) -> This is the state where data is complete.
          
          // In this scheme:
          // Clock Edge N: State is 3. Sample LSB. Transition to State 4. Update data[0].
          // At this edge, `done` should become 1. Since next cycle state will be 4 (from prev logic?), 
          // we need to ensure `done` is 1 when state is 4.
          // Clock Edge N+1: State is 4. `done` remains 1.
          // Clock Edge N+2: We need `done` to go back to 0. So state must change from 4 to something else (e.g., 0 or a "Done" state).
          
          // Let's adjust the transition logic inside State 4 block:
          // Instead of going directly to 0, we stay in a state that indicates "Data Ready" for one cycle.
          // Actually, simpler: 
          // If we are in state 3, we sample LSB and move to a temporary "Ready" state (let's call it 5, or just use 4 as ready).
          // If we move to state 4 on the clock edge where data is final:
          //   - data[0] <= in
          //   - state <= 4
          // Then define `done` = (state == 4) ? 1 : 0.
          // Now, in state 4 logic (next cycle):
          //   - state <= 0 (return to idle)
          // This ensures:
          // Cycle T (Edge): Enter State 4, data updated, done=1.
          // Cycle T+1: Exit State 4 to 0, done becomes 0.
          // Cycle T+2: Idle.
          // This matches "stays 1 for exactly one clock cycle".
          
          state   <= 4; 
          // Note: I will rewrite the case statement logic below to implement this specific flow cleanly.
        end
      endcase
      
      // Combinational output for done based on state
      if (state === 4) begin
        done <= 1;
      end else begin
        done <= 0;
      end
    end
  end

endmodule
