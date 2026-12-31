module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;
  reg        found_reg;

  // State encoding
  // S0: No match / Start
  // S1: Matched '1' (first bit of 101)
  // S2: Matched '10' (first two bits of 101)
  parameter S0 = 3'd0;
  parameter S1 = 3'd1;
  parameter S2 = 3'd2;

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
               state <= S1; // Overlapping '1' keeps us in S1

        S2: if (in == 1'b1)
               state <= S1; // Match complete, new sequence starts with this '1'
             else
               state <= S0;
      endcase
    end
  end

  // Determine 'found' based on current state and incoming bit
  always @(*) begin
    found_reg = 1'b0;
    if (state == S2 && in == 1'b1)
      found_reg = 1'b1;
  end

  assign found = found_reg;

endmodule
