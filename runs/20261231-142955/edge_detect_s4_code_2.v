module edge_detect (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output reg  pulse
);

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      pulse   <= 0;
      // We need a history bit to store the previous value of 'in'.
      // Since we cannot declare extra regs inside the always block scope easily without 
      // redefining them every time or using a separate process, 
      // we must handle the history logic carefully within this single block.
      // However, the prompt implies a single module with specific ports. 
      // A rising edge detector requires storing the previous input state.
      // Let's assume we can add internal wires/regs as needed for implementation details
      // while keeping the interface exact.
    end else begin
      pulse   <= 0;
      
      // Logic: Rising edge if current is 1 and previous was 0.
      // To do this, we need to know 'in' from the last cycle.
      // Since we only have one always block, we store the previous 'in' in a reg.
      // But wait, the standard way with one reg for output usually involves 
      // checking the current input against a stored previous value.
      
      // Correct approach:
      // 1. Check reset.
      // 2. If not reset, update the stored previous value to the current 'in'.
      // 3. Set pulse if (current 'in' == 1) AND (stored previous == 0).
      
      // However, non-blocking assignments happen simultaneously.
      // We need a separate register for the history of 'in'.
      reg prev_in;
      
      if (in == 1'b1 && prev_in == 1'b0) begin
        pulse <= 1;
      end
      
      // Update previous input for next cycle
      prev_in <= in;
    end
  end

endmodule
