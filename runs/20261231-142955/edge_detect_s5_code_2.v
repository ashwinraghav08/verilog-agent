module edge_detect (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output reg  pulse
);

  reg pre_sample;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      pulse <= 1'b0;
      pre_sample <= 1'b0;
    end else begin
      // On the rising edge, check if current input is 1 and previous was 0
      if (in == 1'b1 && pre_sample == 1'b0) begin
        pulse <= 1'b1;
      end else begin
        pulse <= 1'b0;
      end
      // Update the previous sample for the next clock cycle
      pre_sample <= in;
    end
  end

endmodule
