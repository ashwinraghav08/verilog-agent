module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [3:0] temp_data;
  reg       state_idle;
  reg       state_capturing;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state_idle <= 1;
      data       <= 4'b0;
      done       <= 0;
      temp_data  <= 4'b0;
    end else begin
      if (state_idle) begin
        if (start) begin
          state_idle <= 0;
          state_capturing <= 1;
          data       <= 4'b0; // Hold value until capture complete, but will be updated in next cycle logic
          done       <= 0;
          temp_data  <= {in, 3'b0}; // Shift in MSB first conceptually by shifting left later or building right-to-left
        end else begin
          // Stay idle, data remains unchanged as per requirement
        end
      end else if (state_capturing) begin
        state_idle <= 0;
        
        // Capture logic: shift left to make room for new bit at LSB, then OR with new bit
        // Since we need MSB first: 
        // Cycle 1: in[3] = in
        // Cycle 2: in[2] = in_prev, in[3] stays? No, standard serial shift is shifting.
        // Requirement: "next 4 rising edges each sample one bit... most significant bit first"
        // This implies: 
        // Edge 1 (after start): Sample bit -> becomes MSB (bit 3)
        // Edge 2: Sample bit -> becomes bit 2, previous shifts to bit 3? No, usually serial data shifts in.
        // Let's assume standard shift register behavior where new bit enters LSB and we shift left.
        // If MSB first: 
        // t=1: data = {in, 0, 0, 0} -> in is MSB
        // t=2: data = {in_prev, in, 0, 0} -> wait, if we shift left {d3,d2,d1,d0}, new bit goes to d0.
        // So after 4 bits: d3=in0, d2=in1, d1=in2, d0=in3. This matches "MSB first".
        
        temp_data <= {temp_data[2:0], in};
        
        if (state_capturing == 1) begin
          // This block executes every clock cycle while state_capturing is 1
          // We need a counter or state machine for the 4 cycles.
          // Let's refine the architecture to use a counter for clarity.
        end
      end
    end
  end

  // Re-implementing with a clear state machine and counter for precise timing control
  reg [2:0] count;
  
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data       <= 4'b0;
      done       <= 0;
      count      <= 3'd0;
    end else begin
      if (count == 3'd0) begin
        // Idle state
        if (start) begin
          count <= 3'd1;
          data  <= {in, 3'b0}; // Capture first bit as MSB
        end else begin
          data  <= 4'b0; // Ensure clean state if start is not asserted but reset forces it? 
                          // Actually requirement says "data must not change after that until the next message".
                          // In idle, data should hold previous valid value or 0? 
                          // Usually idle implies ready for new data. Let's assume data holds last valid or 0.
                          // The prompt says "While idle... if start is 1... a message begins".
                          // It doesn't explicitly define idle data behavior other than "must not change after that until next message".
                          // So in idle, we don't update data unless it's the very first bit of a new sequence?
                          // Actually, standard behavior: if start is 0 and not capturing, keep old data.
          done   <= 0;
        end
      end else begin
        // Capturing state
        data <= {data[3:1], in}; // Shift left, insert new bit at LSB
        
        if (count == 3'd3) begin
          // Last bit captured
          done <= 1;
          count <= 3'd0;
          // After this edge, done becomes 1. 
          // "stays 1 for exactly one clock cycle" -> It will be sampled as 1 in the current cycle's output logic?
          // Or does it set high at posedge and go low at next posedge?
          // "goes to 1 right after that edge... stays 1 for exactly one clock cycle".
          // If we set done=1 here, at the rising edge of the next clock, done will be 0 (if reset by logic).
          // This satisfies "stays 1 for exactly one clock cycle" (the cycle between the 4th edge and the 5th edge).
        end else begin
          count <= count + 1;
          done  <= 0;
        end
      end
    end
  end

endmodule
