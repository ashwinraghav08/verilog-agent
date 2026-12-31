module edge_detect (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output reg  pulse
);

reg pre_sample;

always @(posedge clk or negedge rst_n) begin
  if (!rst_n) begin
    pulse   <= 0;
    pre_sample <= 0;
  end else begin
    if (in && !pre_sample) begin
      pulse   <= 1;
    end else begin
      pulse   <= 0;
    end
    pre_sample <= in;
  end
end

endmodule
