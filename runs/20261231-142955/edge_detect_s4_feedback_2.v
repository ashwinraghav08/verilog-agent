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
      prev_in       <= in;
      pulse         <= (in && ~prev_in);
    end
  end

endmodule
