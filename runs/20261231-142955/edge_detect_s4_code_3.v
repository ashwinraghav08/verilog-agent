module edge_detect (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output reg  pulse
);

  reg prev_in;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      prev_in <= 1'b0;
      pulse   <= 1'b0;
    end else begin
      // Rising edge: current is 1 and previous was 0
      if (in == 1'b1 && prev_in == 1'b0) begin
        pulse <= 1'b1;
      end else begin
        pulse <= 1'b0;
      end
      
      // Update history for next cycle
      prev_in <= in;
    end
  end

endmodule
