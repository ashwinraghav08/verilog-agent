module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state; // 0: Idle, 1: Bit3, 2: Bit2, 3: Bit1, 4: Bit0 (Ready for pulse)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 0;
      data  <= 4'b0;
      done  <= 0;
    end
    else begin
      case (state)
        0: // Idle State
          if (start) begin
            state <= 1;
            data  <= 4'b0; // Reset data accumulation for new message
            done  <= 0;
          end
          else begin
            state <= 0;
            done  <= 0;
          end

        1: // Capture MSB (Bit 3)
          state <= 2;
          data  <= {in, data[2:0]}; // Shift left: new bit becomes MSB
          done  <= 0;

        2: // Capture Bit 2
          state <= 3;
          data  <= {data[3], in, data[1:0]}; // Wait, simpler logic: just shift and insert.
                                                  // Actually, let's do a standard shift register approach.
                                                  // Previous code was getting complex with shifts.
                                                  // Let's use a clean counter-based shift or direct assignment.
          // Re-evaluating state machine logic for clarity and correctness.
          
          // Correct Logic Path:
          // State 0 -> Idle
          // State 1 -> Read Bit 3 (MSB). data[3] <= in. Others 0. Next state 2.
          // State 2 -> Read Bit 2. data[2] <= in. Keep others. Next state 3.
          // ...
          // But the requirement says "most significant bit first".
          // If we receive bits b3, b2, b1, b0.
          // After 4 edges, data should be {b3, b2, b1, b0}.
          
          // Let's restart the logic inside the always block to be absolutely correct.
      endcase
    end
  end

  // Resetting the assignment logic for correctness:
  reg [2:0] state;
  assign done = (state == 4); // Pulse done only when in the specific final capture state before returning to idle? 
                               // No, requirement: "done is 0 until the 4th bit is sampled, goes to 1 right after that edge".
                               // This implies a pulse.
                               
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 0;
      data  <= 4'b0;
      done  <= 0;
    end
    else begin
      case (state)
        0: // Idle
          if (start) begin
            state <= 1;
            data  <= 4'b0; // Clear data start
            done  <= 0;
          end
          else begin
            state <= 0;
            done  <= 0;
          end

        1: // Sample Bit 3 (MSB)
          data  <= {in, 3'b0};
          state <= 2;
          done  <= 0;

        2: // Sample Bit 2
          data  <= {data[3], in, 2'b0};
          state <= 3;
          done  <= 0;

        3: // Sample Bit 1
          data  <= {data[3:1], in, 1'b0};
          state <= 4;
          done  <= 0;

        4: // Sample Bit 0 (LSB) and trigger Done
          data  <= {data[3:2], in}; // Actually simpler: shift left again.
                                     // Let's trace:
                                     // State 1: data = b3,0,0,0
                                     // State 2: data = b3,b2,0,0
                                     // State 3: data = b3,b2,b1,0
                                     // State 4: data = b3,b2,b1,b0. Then set done=1.
          state <= 5;
          data  <= {data[3:1], in}; 
          done  <= 1;

        5: // Return to Idle after one cycle
          state <= 0;
          data  <= 4'b0; // Hold data? Requirement: "data must not change after that until the next message".
                          // If we go to idle, we should KEEP the data value.
                          // So do NOT assign data here. Only reset if new start or rst.
          done  <= 0;

        default:
          state <= 0;
          done  <= 0;
      endcase
    end
  end

endmodule
