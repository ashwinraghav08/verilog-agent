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
        // The 'pre' signal holds the value of 'in' from the previous cycle.
        // On the rising edge, we capture the current 'in'.
        // However, to detect a transition from 0 to 1 in this specific cycle,
        // we need the value of 'in' before this edge (which is the value of pre)
        // and the value of 'in' after this edge (which is the current input).
        
        // Let's structure it carefully:
        // 1. Capture current in into a temporary or just use logic.
        // Actually, standard way: 
        //   pre <= in; (captures value before update)
        //   pulse = (in && !pre);
        
        reg pre;
        
        if (!rst_n) begin
            pre <= 0;
            pulse <= 0;
        end
        else begin
            pre <= in;           // Sample 'in' for the next cycle comparison
            if (in == 1'b1 && pre == 1'b0)
                pulse <= 1'b1;
            else
                pulse <= 1'b0;
        end
    end
end

endmodule
