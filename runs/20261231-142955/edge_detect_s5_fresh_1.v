module edge_detect (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output reg  pulse
);

always @(posedge clk or negedge rst_n) begin
  if (!rst_n) begin
    pulse <= 0;
  end else begin
    // Compare current sample with previous state
    if (in && !pre_sample) begin
      pulse <= 1;
    end else begin
      pulse <= 0;
    end
  end
  
  // Update previous sample for next cycle
  pre_sample <= in;
end

// Declare internal register to store the previous input value
reg pre_sample;

initial begin
  pre_sample = 0;
end

endmodule
