module edge_detect (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output reg  pulse
);

  reg prev_in;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      pulse <= 1'b0;
      prev_in <= 1'b0;
    end else begin
      prev_in <= in;
      
      if (in && !prev_in) begin
        pulse <= 1'b1;
      end else begin
        pulse <= 1'b0;
      end
    end
  end

endmodule
