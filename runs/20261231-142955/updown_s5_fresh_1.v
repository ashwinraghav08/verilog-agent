module updown (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       up,
  output reg  [3:0] q
);

always @(posedge clk) begin
  if (!rst_n)
    q <= 4'd0;
  else if (up)
    q <= q + 1'b1;
  else
    q <= q - 1'b1;
end

endmodule
