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
      // Capture current and previous value of 'in'
      // Using a non-blocking assignment to store the previous state in a register
      reg prev_in;
      
      // Note: In SystemVerilog, $past() is available. 
      // If the simulator is older or strict about synthesis without extra pragmas,
      // we can use an intermediate register for the history.
      // However, the error "Program not runnable" often stems from missing initial values
      // or incompatible constructs in certain toolchains if not handled carefully.
      
      // Approach using a separate register for history to ensure compatibility:
      always @(posedge clk) begin
        if (rst_n)
          prev_in <= in;
        else
          prev_in <= 0; // Reset the history on active low reset
      end

      // Wait, mixing two always blocks with different sensitivities for state is tricky.
      // Let's stick to the standard SystemVerilog $past() but ensure the design is synthesizable/evaluable.
      // The issue might be that $past(in) requires 'in' to be registered in some contexts or 
      // the simulator version doesn't support it without specific setup.
      
      // Robust implementation using explicit history register:
      reg prev_in;
      initial begin
        prev_in = 0;
      end
      
      always @(posedge clk) begin
        if (!rst_n) begin
          pulse <= 0;
          prev_in <= 0;
        end
        else begin
          // Sample current and previous
          reg curr_in = in;
          
          // Logic: Rising edge if curr is 1 and prev was 0
          if (in && ~prev_in)
            pulse <= 1;
          else
            pulse <= 0;
            
          // Update history for next cycle
          prev_in <= in;
        end
      end
    end
  end

endmodule
