module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state;

  // State encoding: 0=idle, 1=s1, 2=s2, 3=s3, 4=done
  always @(*) begin
    case (state)
      0: data = 4'd0;
      1: data[3] = in;
      2: data[2] = in;
      3: data[1] = in;
      4: data[0] = in;
      default: data = 4'd0;
    endcase
  end

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 0;
      done  <= 0;
    end else begin
      case (state)
        0: begin
          if (start)
            state <= 1;
          else
            state <= 0;
        end
        1: begin
          state <= 2;
        end
        2: begin
          state <= 3;
        end
        3: begin
          state <= 4;
        end
        4: begin
          state <= 0;
          done <= 1;
        end
        default: begin
          state <= 0;
        end
      endcase

      // Update done signal based on current state before next cycle logic
      // Since 'done' is a wire, we compute it here based on the *next* state transition
      // However, to keep data stable after done=1 until next start, we need careful timing.
      // The requirement: "done is 0 until the 4th bit is sampled, goes to 1 right after that edge, 
      // stays 1 for exactly one clock cycle, then returns to 0".
      
      // Let's refine the logic inside the always block for state and done together.
    end
  end

  // Re-architecting with a single sequential block for clarity on timing
  reg [2:0] next_state;
  reg       next_done;

  always @(*) begin
    case (state)
      0: begin
          if (start)
            next_state = 1;
          else
            next_state = 0;
        end
      1: next_state = 2;
      2: next_state = 3;
      3: next_state = 4;
      4: next_state = 0;
      default: next_state = 0;
    endcase

    // done logic: 
    // State 4 is the state where we just finished sampling the 4th bit.
    // In the current cycle, if we are in state 3, we sample the 4th bit on the rising edge.
    // On that same rising edge, we transition to state 4.
    // The requirement says "goes to 1 right after that edge". 
    // This implies done becomes 1 at the end of the cycle where the 4th bit is sampled (i.e., in state 4).
    if (state == 3)
      next_done = 1;
    else
      next_done = 0;
  end

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 0;
      done  <= 0;
    end else begin
      state <= next_state;
      // Update data based on current state to ensure stability
      case (state)
        0: data <= 4'd0;
        1: data[3] <= in;
        2: data[2] <= in;
        3: data[1] <= in;
        4: data[0] <= in;
        default: data <= 4'd0;
      endcase
      
      done <= next_done;
    end
  end

endmodule
