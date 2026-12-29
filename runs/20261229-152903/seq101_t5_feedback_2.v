module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= 3'b000;
    else begin
      case (state)
        3'b000: // Expecting '1'
          if (in == 1'b1)
            state <= 3'b001;
          else
            state <= 3'b000;

        3'b001: // Matched '1', expecting '0'
          if (in == 1'b0)
            state <= 3'b010;
          else if (in == 1'b1)
            state <= 3'b001;
          else
            state <= 3'b000;

        3'b010: // Matched '10', expecting '1' to complete
          if (in == 1'b1)
            state <= 3'b001; // Completed sequence, last bit is '1' (allows overlap)
          else
            state <= 3'b000;

        default: state <= 3'b000;
      endcase
    end
  end

  assign found = (state == 3'b010 && in == 1'b1);

endmodule
