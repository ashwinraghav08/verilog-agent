module edge_detect (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output reg  pulse
);

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      pulse <= 1'b0;
    end else begin
      // Store the previous value of 'in'
      // We can use a separate register or infer it from the current state logic.
      // Since we need to compare current 'in' with the previous sample,
      // we must store the previous sample in a register within this module.
      
      reg prev_in;
      always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
          prev_in <= 1'b0;
        else
          prev_in <= in;
      end

      // Logic for the edge detection output
      // Rising edge: current in is 1 and previous in was 0
      if (in && !prev_in) begin
        pulse <= 1'b1;
      end else begin
        pulse <= 1'b0;
      end
    end
  end

endmodule
