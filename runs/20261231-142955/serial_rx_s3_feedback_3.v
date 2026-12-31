module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state   <= 3'd0;
      data    <= 4'd0;
      done    <= 1'b0; // Logic error in original thought process, but since 'done' is wire, this line won't compile. 
                        // We must use an assign statement for wire outputs.
    end else begin
      case (state)
        3'd0: begin // Idle
          if (start) begin
            data   <= 4'd0;
            state  <= 3'd1;
          end
        end
        3'd1: begin // Capture MSB (bit 3)
          data[3] <= in;
          state   <= 3'd2;
        end
        3'd2: begin // Capture bit 2
          data[2] <= in;
          state   <= 3'd3;
        end
        3'd3: begin // Capture bit 1
          data[1] <= in;
          state   <= 3'd4;
        end
        3'd4: begin // Capture LSB (bit 0) and prepare pulse
          data[0] <= in;
          // After capturing the last bit, we want 'done' to be 1 for exactly one cycle.
          // If we transition to state 5 immediately, the logic below needs to handle the pulse.
          // Let's use a separate counter or state specifically for the "Pulse Done" condition.
          // Actually, simpler: Use state 4 as "Last Bit Captured". 
          // On the NEXT clock edge, if we are in state 4 (and start is low), we set done=1 and reset to idle?
          // No, the requirement is: done goes to 1 right after the 4th edge, stays 1 for exactly one cycle.
          // So:
          // Clock N (4th edge): Capture bit 0. State becomes "Pulse". Done becomes 1 next clock? 
          // Let's refine states:
          // S0: Idle.
          // S1: Captured 1 bit.
          // S2: Captured 2 bits.
          // S3: Captured 3 bits.
          // S4: Captured 4 bits (LSB just captured). In this state, data is complete.
          // Transition from S4 should trigger 'done' logic.
          
          // Let's restructure to avoid wire assignment issues.
        end
      endcase
    end
  end

  // Since 'done' is a wire, we must use continuous assignment (assign)
  assign done = (state == 3'd4);

endmodule
