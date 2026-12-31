module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg        [3:0] data,
  output wire       done
);

  reg [1:0] state; 
  // State encoding:
  // 2'b00: IDLE (Waiting for start)
  // 2'b01: BIT3 (Sampling MSB)
  // 2'b10: BIT2 (Sampling bit 2)
  // 2'b11: BIT1 (Sampling bit 1)
  // 2'd00: WAIT_DONE (Data sampled, done=1, waiting to reset) -> Wait, this conflicts with IDLE.
  // Let's use 3 bits or just logic the flow. Since we need a distinct state for "Done Active", let's use 2 bits:
  // 00: Idle
  // 01: Sample Bit 3
  // 10: Sample Bit 2
  // 11: Sample Bit 1
  // Next state from 11? 
  // If we sample Bit 1 on current edge, we move to a "Done" state next.
  // Let's add a specific state for the "done=1" phase.
  
  reg [2:0] sm_state;
  
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      sm_state <= 3'd0; // IDLE
      data     <= 4'd0;
      done     <= 1'b0;
    end else begin
      case (sm_state)
        3'd0: begin // IDLE
          if (start) begin
            sm_state <= 3'd1; // Start sampling MSB
            data     <= 4'd0;
            done     <= 1'b0;
          end else begin
            done <= 1'b0;
          end
        end
        
        3'd1: begin // Sample Bit 3 (MSB)
          data[3] <= in;
          sm_state <= 3'd2;
          done    <= 1'b0;
        end
        
        3'd2: begin // Sample Bit 2
          data[2] <= in;
          sm_state <= 3'd3;
          done    <= 1'b0;
        end
        
        3'd3: begin // Sample Bit 1
          data[1] <= in;
          sm_state <= 3'd4; // Transition to "Done Active" state
          done    <= 1'b0; 
          // Note: We just sampled the last bit. 'done' is 0 here.
          // In the next cycle, we will be in state 4, where done becomes 1.
        end
        
        3'd4: begin // Done Active (Wait cycle)
          // Data is already fully loaded in previous cycle.
          // We hold this state for one clock cycle to assert 'done'.
          sm_state <= 3'd0; // Reset to IDLE after 1 cycle
          data     <= data; // Hold data
          done     <= 1'b1; // Assert done
        end
        
        default: begin
          sm_state <= 3'd0;
          done     <= 1'b0;
        end
      endcase
    end
  end

endmodule
