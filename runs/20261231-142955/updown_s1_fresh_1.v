module updown (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       up,
  output reg  [3:0] q
);

always @(posedge clk) begin
  if (~rst_n) begin
    q <= 4'd0;
  end else if (up) begin
    if (q == 4'd15)
      q <= 4'd0;
    else
      q <= q + 4'd1;
  end else begin
    if (q == 4'd0)
      q <= 4'd15;
    else
      q <= q - 4'd1;
  end
end

endmodule
