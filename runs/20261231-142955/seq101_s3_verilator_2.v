module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;
  reg found_reg;

  parameter S0 = 3'd0; // No match yet
  parameter S1 = 3'd1; // Matched '1' (first bit of 101)
  parameter S2 = 3'd2; // Matched '10' (first two bits of 101)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= S0;
    else begin
      case (state)
        S0: if (in == 1'b1)
               state <= S1;
             else
               state <= S0;

        S1: if (in == 1'b0)
               state <= S2;
             else if (in == 1'b1)
               state <= S1; // Overlapping '1' resets to start of pattern
             else
               state <= S0;

        S2: if (in == 1'b1)
               state <= S1; // Match found! Reset to S1 for potential overlap
             else
               state <= S0;
      endcase
    end
  end

  assign found = (state == S2 && in);

endmodule
