module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] count;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data <= 4'd0;
      count <= 3'd0;
    end else if (start) begin
      // Start of a new message
      data <= 4'd0;
      count <= 3'd0;
    end else begin
      case (count)
        2'd0: begin
          data[3] <= in;
          count   <= 1;
        end
        2'd1: begin
          data[2] <= in;
          count   <= 2;
        end
        2'd2: begin
          data[1] <= in;
          count   <= 3;
        end
        2'd3: begin
          // Last bit sampled
          data[0] <= in;
          // Count stays at 3 so 'done' becomes 1, but we need to ensure it turns off next cycle.
          // To make 'done' pulse for exactly one cycle after the last edge:
          // If count is 3 now, on the *next* clock edge (if start=0), we want done=1.
          // Then on the clock after that, if count is still 3 (because we didn't increment), 
          // we need a mechanism to reset 'done' or change state.
          
          // Correct logic for single-cycle pulse:
          // We cannot simply set count to something else if we need it to stay at 3 to detect the pulse condition again?
          // Actually, simpler approach: Use a separate flag or state transition.
          // Let's use a specific state where done=1, and immediately transition to done=0 on next clock while keeping count logic intact?
          // No, if we increment count, the case statement changes.
          
          // Strategy: 
          // State 0 (Idle): count=0. done=0.
          // On start: reset to State 0.
          // Capture bits 0..2 normally, incrementing count.
          // When capturing bit 3 (LSB), we are in the "last capture" step.
          // After this capture, we need 'done' to be 1 for one cycle.
          // We can do this by setting a flag `pulse_done`.
          
          data[0] <= in;
          // Do not increment count yet, or handle the done logic differently.
          // Let's try a different state encoding:
          // 0: Idle (start=0)
          // 1: Capturing bit 0 (MSB)
          // 2: Capturing bit 1
          // 3: Capturing bit 2
          // 4: Captured bit 3 (LSB), Pulse Done, then reset.
          
          count <= 4; 
        end
      endcase
    end
  end
  
  // This block handles the 'done' output generation based on the state machine logic above
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      done <= 1'b0;
    end else if (count == 4) begin
      done <= 1'b1;
    end else begin
      done <= 1'b0;
    end
  end

endmodule
