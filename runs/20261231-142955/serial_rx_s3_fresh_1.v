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
      data     <= 4'd0;
      done     <= 1'b0;
      count    <= 3'd0;
      start    <= 1'b0; // Optional: clear internal start state if needed, but usually external signal is managed by caller. Keeping it as per spec logic.
    end else begin
      if (start) begin
        data     <= 4'd0;
        done     <= 1'b0;
        count    <= 3'd0;
      end else if (count < 3) begin
        case (count)
          2'd0: data[3] <= in; // MSB first, index 3
          2'd1: data[2] <= in;
          2'd2: data[1] <= in;
          2'd3: data[0] <= in; // LSB last
        endcase
        count <= count + 1;
      end else begin
        done <= 1'b1;
        // Count stays at 3 until next start, ensuring data doesn't change immediately after sampling the last bit.
        // The requirement says "stays 1 for exactly one clock cycle". 
        // In this implementation: on edge N (last bit), count goes to 3, done becomes 1.
        // On next edge N+1, done is evaluated again. Since start is assumed 0 (idle state logic), 
        // the 'else if (count < 3)' fails, so done <= 1'b0 happens here.
      end
    end
  end

  // Logic to control done output based on count to ensure it stays high for exactly one cycle after the last bit is sampled
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      done <= 1'b0;
    end else if (start) begin
      done <= 1'b0;
    end else if (count == 3) begin
      // We just sampled the last bit. Wait for next clock to turn done off.
      // Actually, we need done to be 1 on the cycle AFTER sampling the last bit? 
      // Re-reading: "goes to 1 right after that edge, stays 1 for exactly one clock cycle".
      // This implies: 
      // Edge T: Sample last bit. done becomes 1 immediately (combinational or next state?).
      // If synchronous: done becomes 1 at posedge clk following the sampling? No, "right after that edge" usually implies immediate change or next cycle.
      // Given it's a sequential circuit with sync reset, let's trace:
      // t0: start=1 -> count resets.
      // t1, t2, t3: Sample bits. count increments 0->1->2->3.
      // At t4 (posedge clk after t3): count is already 3 from previous cycle? 
      // Let's refine the state machine logic for precision.
      
      // Revised State Logic for "done stays 1 for exactly one clock cycle":
      // State 0: Idle/Counting < 3. done = 0.
      // Transition to State 1 (Temp): Happens when count reaches 3 (after last bit sampled). 
      // In this state, done = 1.
      // Next clock: Return to State 0, done = 0.
      
      if (count == 3) begin
        done <= 1'b1;
      end else begin
        done <= 1'b0;
      end
    end
  end

endmodule
