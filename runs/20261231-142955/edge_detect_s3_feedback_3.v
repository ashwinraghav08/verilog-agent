module edge_detect (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output reg  pulse
);

  reg prev_in;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      pulse   <= 0;
      prev_in <= 0;
    end else begin
      // Rising edge detection: current is 1 and previous was 0
      if (in && !prev_in)
        pulse <= 1;
      else
        pulse <= 0;
      
      // Update previous state for next cycle
      prev_in <= in;
    end
  end

endmodule
