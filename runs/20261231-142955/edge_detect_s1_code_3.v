module edge_detect (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output reg  pulse
);

always @(posedge clk) begin
    if (!rst_n)
        pulse <= 0;
    else begin
        reg pre_in;
        // Capture the current input value to be used as the "previous" sample in the next cycle.
        pre_in <= in;
        
        // Check for rising edge: current input is 1 and stored previous input is 0.
        if (in && !pre_in)
            pulse <= 1'b1;
        else
            pulse <= 1'b0;
    end
end

endmodule
