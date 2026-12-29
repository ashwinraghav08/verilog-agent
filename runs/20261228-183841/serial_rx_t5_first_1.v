module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state; // 0: Idle, 1: Bit0, 2: Bit1, 3: Bit2, 4: Bit3/Finish
  
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 0;
      data  <= 0;
      done  <= 0;
    end else begin
      case (state)
        0: // Idle
          if (start) begin
            state <= 1;
            data  <= {3'b000, in}; // Load MSB first
          end else begin
            state <= 0;
            done  <= 0;
          end
          
        1: // Sample Bit 0 (MSB)
          if (!start) begin // Only proceed if start remains high or goes low? 
                             // Requirement says "if start is 1 on a rising edge... a message begins. The next 4 rising edges..."
                             // This implies the sequence starts immediately after the start edge.
                             // Usually, 'start' acts as a trigger and stays high for one cycle or just triggers.
                             // Interpretation: Start pulse triggers state machine. 
                             // Let's assume standard UART-like behavior where we sample 4 bits regardless of subsequent 'start' logic unless reset.
                             // However, the prompt says "if start is 1 on a rising edge... The next 4 rising edges".
                             // This implies the sequence is triggered by the edge, not maintained by hold time of 'start'.
                             // So we transition states on every clock edge after the trigger.
            state <= 2;
          end

        2: // Sample Bit 1
          if (!start) begin 
             // Wait, if 'start' goes back to 0 immediately, does it stop?
             // "While idle, if start is 1 on a rising edge... The next 4 rising edges each sample one bit".
             // This phrasing suggests the counting happens automatically for 4 cycles after the trigger.
             // But what if 'start' goes low before 4 bits are received? 
             // Standard interpretation: The 'start' signal initiates the reception window. 
             // If we strictly follow "next 4 rising edges", we count 4 clocks regardless of 'start' value afterwards, 
             // UNLESS the requirement implies 'start' must remain high or define the frame.
             // Re-reading: "if start is 1 on a rising edge... a message begins. The next 4 rising edges each sample one bit".
             // This strongly suggests an automatic counter of 4 bits following the trigger edge.
             // However, usually in such problems, if 'start' drops, we might need to handle it or assume it's stable during transmission.
             // Let's assume the simplest state machine driven by the clock after the initial trigger.
             // But wait, if I just increment state on every clock, how do I know when to sample 'in'?
             // "The next 4 rising edges each sample one bit". 
             // This implies: Trigger -> Edge1 (Sample B0) -> Edge2 (Sample B1) -> Edge3 (Sample B2) -> Edge4 (Sample B3).
             // So the state machine advances on every clock edge.
             
             // Correction on logic above: The previous `if (!start)` inside state 1 was wrong based on "next 4 rising edges".
             // It should simply advance state.
          end
          
          // Let's refine the state machine to be purely sequential after the trigger:
          // State 0: Idle
          // State 1: Received Bit 0 (MSB)
          // State 2: Received Bit 1
          // State 3: Received Bit 2
          // State 4: Received Bit 3 (LSB) -> Transition to Done/Idle
          
          if (state == 0) begin
            if (start) state <= 1;
            else state <= 0;
          end else if (state == 1) begin
            data[3] <= in; // Sample MSB
            state <= 2;
          end else if (state == 2) begin
            data[2] <= in;
            state <= 3;
          end else if (state == 3) begin
            data[1] <= in;
            state <= 4;
          end else if (state == 4) begin
            data[0] <= in; // Sample LSB
            state <= 0;   // Reset to idle
            done <= 1;    // Set done for this cycle
          end
          
          // Handle 'done' logic specifically:
          // "done is 0 until the 4th bit is sampled, goes to 1 right after that edge, stays 1 for exactly one clock cycle"
          // My state machine above sets done <= 1 in state 4 transition. 
          // But if state goes back to 0 immediately on next clock, done will be 0 on the next clock naturally unless latched?
          // No, 'done' is a wire driven by logic.
          // If I set done <= 1 only when entering state 4 (which happens after 4th edge), 
          // then on the very next clock (when state becomes 0), done must be forced to 0.
          
          // Let's restructure for clarity and correctness regarding the "stay 1 for exactly one cycle" requirement.
          // Actually, if I use a single always block for state and data, I can compute 'done' based on current state.
          // If state is 4 (meaning we just finished sampling the 4th bit), then done = 1.
          // But wait, the transition happens at the rising edge.
          // Clock Edge -> Sample Bit 3 -> State becomes 4 -> done should be 1.
          // Next Clock Edge -> State becomes 0 -> done should be 0.
          
          // Let's rewrite the logic cleanly in one block.
      endcase
    end
    
    // Re-evaluating the single block approach for 'done' timing:
    // If I put everything in one `always @(posedge clk)`, I can handle state and done together.
  end

  // Let's restart the logic inside a clean always block to ensure timing is perfect.
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 0;
      data  <= 4'b0000;
      done  <= 0;
    end else begin
      case (state)
        0: begin // Idle
          if (start) begin
            state <= 1;
            data  <= 4'b0000; // Initialize data, will be overwritten by sampling
            done  <= 0;       // Start is 0 until 4th bit sampled
          end else begin
            state <= 0;
            done  <= 0;
          end
        end
        
        1: begin // Sample MSB (Bit 3)
          data[3] <= in;
          state   <= 2;
          done    <= 0;
        end
        
        2: begin // Sample Bit 2
          data[2] <= in;
          state   <= 3;
          done    <= 0;
        end
        
        3: begin // Sample Bit 1
          data[1] <= in;
          state   <= 4;
          done    <= 0;
        end
        
        4: begin // Sample LSB (Bit 0)
          data[0] <= in;
          state   <= 0;
          done    <= 1; // Set done for this cycle (the one where we just sampled the last bit)
        end
        
        default: begin
          state  <= 0;
          data   <= 4'b0000;
          done   <= 0;
        end
      endcase
    end
  end

endmodule
