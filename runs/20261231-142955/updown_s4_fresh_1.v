module updown (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       up,
  output reg  [3:0] q
);

always @(posedge clk) begin
  if (!rst_n) begin
    q <= 4'b0;
  end else if (up) begin
    q <= q + 1'b1;
  end else begin
    q <= q - 1'b1;
  end
end

endmodule
