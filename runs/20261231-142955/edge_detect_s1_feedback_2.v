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
        // We need to store the previous value of 'in'.
        // Since we cannot declare a new variable 'pre' inside the always block in Verilog-2001,
        // we will use a separate register for the previous input state.
        
        reg pre_in;

        if (!rst_n) begin
            pre_in <= 1'b0;
            pulse <= 1'b0;
        end
        else begin
            // Capture current 'in' for the next cycle as 'pre_in'
            pre_in <= in;

            // Detect rising edge: current 'in' is 1 and previous 'pre_in' was 0
            if (in == 1'b1 && pre_in == 1'b0)
                pulse <= 1'b1;
            else
                pulse <= 1'b0;
        end
    end
end

endmodule
