module edge_detect (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output reg  pulse
);

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      pulse <= 0;
    else
      pulse <= (in && ~$past(in));
  end

endmodule
