module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  // State variables
  reg [1:0] state; // 0: Idle, 1: Sampling Bit 0, 2: Sampling Bit 1, 3: Sampling Bit 2, 4: Sampling Bit 3
  
  assign done = (state == 4);

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 2'b00;
      data <= 4'b0;
    end else begin
      case (state)
        2'b00: begin // Idle
          if (start) begin
            state <= 2'b01;
          end
        end
        2'b01: begin // Sampling MSB (Bit 3)
          data[3] <= in;
          state   <= 2'b10;
        end
        2'b10: begin // Sampling Bit 2
          data[2] <= in;
          state   <= 2'b11;
        end
        2'b11: begin // Sampling Bit 1
          data[1] <= in;
          state   <= 2'b100;
        end
        2'b100: begin // Sampling LSB (Bit 0)
          data[0] <= in;
          state   <= 2'b00;
          // State transition back to idle happens on the next edge,
          // but we need 'done' to be high for one cycle after this edge.
          // Since state becomes 0 here, done will become 0 on the NEXT clock edge.
          // To satisfy "stays 1 for exactly one clock cycle", we rely on the previous state being 4.
          // However, the requirement says: "goes to 1 right after that edge".
          // The sampling of the last bit happens on the current edge.
          // So at the end of this block, state is 0. On the NEXT positive edge, done will be evaluated based on new state (0).
          // This means 'done' would go low immediately if we just change state to 0.
          // We need a mechanism to hold 'done' high for one cycle.
          
          // Let's re-evaluate the timing logic strictly:
          // 1. Start detected -> state=1.
          // 2. Edge 1 (Bit 3) -> state=2. done=0.
          // 3. Edge 2 (Bit 2) -> state=3. done=0.
          // 4. Edge 3 (Bit 1) -> state=4. done=1. (This is the cycle where we hold it high?)
          //    Wait, the prompt says: "goes to 1 right after that edge [the 4th bit sampling edge]".
          //    If we sample the 4th bit on the current edge, and then transition state, 
          //    the 'done' signal is combinational based on state.
          //    If state becomes 0 at the end of this process, done becomes 0 immediately in the same cycle?
          //    No, usually comb logic evaluates after the FF update.
          //    So if state[4] (which we can't use directly as an index easily without a temp var) is set for one cycle...
          
          // Let's refine the state machine to ensure 'done' is high for exactly one cycle after the 4th bit is captured.
          // Sequence:
          // Idle -> (Start) -> State 1 (Ready to capture Bit 3 on next edge)
          // Edge 1 arrives: Capture Bit 3, Move to State 2.
          // Edge 2 arrives: Capture Bit 2, Move to State 3.
          // Edge 3 arrives: Capture Bit 1, Move to State 4.
          // Edge 4 arrives: Capture Bit 0, Move to State 'Done_Hold'.
          // Clock edge occurs: 
          //   - FF updates data and state.
          //   - Combinational logic calculates done based on NEW state.
          
          // Requirement: "goes to 1 right after that edge".
          // If we move to a state where done=1 immediately after the 4th bit capture, 
          // then in the NEXT clock cycle (before sampling next message), done must be 1.
          // Then on the NEXT clock edge (when new start might arrive or idle continues), done goes to 0.
          
          // Revised Plan:
          // State 0: Idle
          // State 1: After Start, waiting for Bit 3
          // State 2: Captured Bit 3, waiting for Bit 2
          // State 3: Captured Bit 2, waiting for Bit 1
          // State 4: Captured Bit 1, waiting for Bit 0. (At end of this cycle, done=0)
          // State 5: Captured Bit 0. data is final. This state forces done=1.
          // Next cycle: Transition back to Idle (State 0), done becomes 0.
          
          if (state == 2'b00 && start) begin
            state <= 2'b01;
          end
          
          else if (state == 2'b01) begin
            data[3] <= in;
            state   <= 2'b10;
          end
          else if (state == 2'b10) begin
            data[2] <= in;
            state   <= 2'b11;
          end
          else if (state == 2'b11) begin
            data[1] <= in;
            state   <= 2'b100;
          end
          else if (state == 4) begin
            data[0] <= in;
            state   <= 2'b101; // State 5: Data ready, done=1
          end
          else if (state == 5) begin
            state <= 2'b00; // Reset to idle for next cycle
          end
        end
      endcase
    end
  end

endmodule
