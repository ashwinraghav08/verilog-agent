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
        reg pre;
        
        // Store the current value of 'in' into 'pre' for use in the next cycle.
        // This effectively holds the value from the previous clock edge.
        pre <= in;
        
        // Determine if a rising edge occurred: current 'in' is 1 and previous 'pre' was 0.
        // Note: 'pre' here holds the value of 'in' from the moment before this update,
        // which satisfies the requirement "sample before it was 0".
        if (in && !pre)
            pulse <= 1'b1;
        else
            pulse <= 1'b0;
    end
end

endmodule
