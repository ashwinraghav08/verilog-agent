module edge_detect (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output reg  pulse
);

  reg prev_in;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      prev_in <= 0;
    else
      prev_in <= in;
  end

  always @(posedge clk) begin
    // Rising edge detector: current is 1 AND previous was 0
    if (in && !prev_in)
      pulse <= 1;
    else
      pulse <= 0;
  end

endmodule
