module edge_detect (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output reg  pulse
);

  reg  previous_in;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      previous_in <= 0;
      pulse       <= 0;
    end else begin
      previous_in <= in;
      if (in && ~previous_in)
        pulse <= 1;
      else
        pulse <= 0;
    end
  end

endmodule
