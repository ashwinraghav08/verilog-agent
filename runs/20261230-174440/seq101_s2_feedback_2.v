module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

reg [2:0] state; // 0: Idle, 1: Saw '1', 2: Saw '10', 3: Matched '101' (Output High)

always @(posedge clk or negedge rst_n) begin
  if (!rst_n)
    state <= 3'b000;
  else begin
    case (state)
      3'b000: // Idle
        if (in)
          state <= 3'b001;
        else
          state <= 3'b000;
        
      3'b001: // Last bit was '1'
        if (in == 1'b0)
          state <= 3'b010; // Sequence "10"
        else if (in == 1'b1)
          state <= 3'b001; // Overlap: "11", second '1' is start of new seq
        else
          state <= 3'b000;

      3'b010: // Last bits were "10"
        if (in == 1'b1)
          state <= 3'b011; // Sequence "101" found, set output
        else if (in == 1'b0)
          state <= 3'b000; // Sequence broken ("100")
        else
          state <= 3'b000;

      3'b011: // Matched "101" (Current Output = 1)
        if (in == 1'b0)
          state <= 3'b010; // Next bit '0' continues the pattern for next match ("...1010..." -> last two are '1','0')
        else if (in == 1'b1)
          state <= 3'b001; // Next bit '1' makes history "...1011", last is '1', start new potential seq
        else
          state <= 3'b000;
    endcase
  end
end

assign found = (state == 3'b011) ? 1'b1 : 1'b0;

endmodule
