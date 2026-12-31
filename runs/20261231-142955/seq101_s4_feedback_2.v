module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] history; // Stores the last 3 sampled bits: {bit_t-2, bit_t-1, bit_t}

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      history <= 3'b000;
    end else begin
      // Shift left by 1 and insert current input at LSB
      // Old: [t-2, t-1, t] -> New: [t-1, t, in]
      history <= {history[1], history[0], in};
    end
  end

  assign found = (history == 3'b101);

endmodule
