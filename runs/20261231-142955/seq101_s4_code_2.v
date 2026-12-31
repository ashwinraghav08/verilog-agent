module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] history; // Stores the last 3 bits: {bit(t-2), bit(t-1), bit(t)}

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      history <= 3'b000;
    end else begin
      // Shift left: [2] gets old [1], [1] gets old [0], [0] gets current 'in'
      history <= {history[1], history[0], in};
    end
  end

  assign found = (history == 3'b101);

endmodule
