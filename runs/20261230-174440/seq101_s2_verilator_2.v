module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

reg [2:0] state;
assign found = (state == 3'b011) ? 1'b1 : 1'b0;

always @(posedge clk or negedge rst_n) begin
  if (!rst_n) begin
    state <= 3'b000;
  end else begin
    case (state)
      3'b000: // Idle
        if (in == 1'b1)
          state <= 3'b001;
        else
          state <= 3'b000;
        
      3'b001: // Last bit was '1'
        if (in == 1'b0)
          state <= 3'b010;
        else if (in == 1'b1)
          state <= 3'b001;
        else
          state <= 3'b000;

      3'b010: // Last two bits were '10'
        if (in == 1'b1)
          state <= 3'b011;
        else
          state <= 3'b000;

      3'b011: // Match found ('101')
        if (in == 1'b0)
          state <= 3'b010;
        else if (in == 1'b1)
          state <= 3'b001;
        else
          state <= 3'b000;
    endcase
  end
end

endmodule
