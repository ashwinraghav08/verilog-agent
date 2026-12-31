module edge_detect (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output reg  pulse
);

always @(posedge clk) begin
    if (!rst_n) begin
        pulse <= 1'b0;
    end else begin
        reg pre_in;
        pre_in <= in;
        
        if (in == 1'b1 && pre_in == 1'b0)
            pulse <= 1'b1;
        else
            pulse <= 1'b0;
    end
end

endmodule
