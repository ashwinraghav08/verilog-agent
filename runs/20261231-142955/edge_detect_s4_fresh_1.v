module edge_detect (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output reg  pulse
);

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      pulse <= 0;
    else begin
      // Sample current value
      wire curr = in;
      // Get previous value (latched on rising edge)
      wire prev = pulse | (~in); 
      
      // Logic: Rising edge occurs if current is 1 and previous was 0.
      // Since 'prev' logic above is flawed for direct comparison, 
      // we need a proper history register.
      
      // Correct implementation using a temporary variable for history
      wire temp_prev;
      if (!rst_n)
        temp_prev <= 0;
      else
        temp_prev <= ~in; // This is incorrect logic flow inside always block with non-blocking
      
      // Let's rewrite cleanly:
      // We need to store the previous value of 'in'.
      reg prev_in;
      
      if (!rst_n)
        begin
          pulse   <= 0;
          prev_in <= 0;
        end
      else
        begin
          prev_in <= in;
          // Rising edge: current (in) is 1 AND previous (prev_in) was 0
          pulse   <= (in && ~prev_in);
        end
    end
  end
  
endmodule
