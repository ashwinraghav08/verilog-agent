module edge_detect (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output reg  pulse,
  output reg  pre
);

always @(posedge clk) begin
    if (!rst_n)
        pre <= 0;
        pulse <= 0;
    else begin
        // Capture the current value of 'in' into 'pre' to be used as the "previous" value in the next cycle.
        pre <= in;
        
        // Check for rising edge: Current (in) is 1 AND Previous (pre, which was the old value) is 0.
        if (in && !pre)
            pulse <= 1'b1;
        else
            pulse <= 1'b0;
    end
end

endmodule
