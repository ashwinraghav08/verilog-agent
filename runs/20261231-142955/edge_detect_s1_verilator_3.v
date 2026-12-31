module edge_detect (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output reg  pulse
);

    // Internal register to store the value of 'in' from the previous cycle
    reg prev_in;

    always @(posedge clk) begin
        if (!rst_n) begin
            prev_in <= 0;
            pulse   <= 0;
        end else begin
            prev_in <= in;
            
            // Rising edge detection: current is 1, previous was 0
            if (in && !prev_in)
                pulse <= 1'b1;
            else
                pulse <= 1'b0;
        end
    end

endmodule
