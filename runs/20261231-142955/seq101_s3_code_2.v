module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;
  reg       found_reg;

  parameter S0 = 3'd0; // Start / No match prefix
  parameter S1 = 3'd1; // Matched '1'
  parameter S2 = 3'd2; // Matched '10'

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state   <= S0;
      found_reg <= 1'b0;
    end else begin
      case (state)
        S0: begin
             if (in == 1'b1)
               state   <= S1;
             else
               state   <= S0;
             found_reg <= 1'b0;
           end

        S1: begin
             if (in == 1'b0)
               state   <= S2;
             else if (in == 1'b1)
               state   <= S1; // Overlapping '1'
             else
               state   <= S0;
             found_reg <= 1'b0;
           end

        S2: begin
             if (in == 1'b1)
               begin
                 state   <= S1; // Match "101", new history ends with '1'
                 found_reg <= 1'b1; // Match detected
               end
             else
               begin
                 state   <= S0;
                 found_reg <= 1'b0;
               end
           end

        default: begin
             state   <= S0;
             found_reg <= 1'b0;
           end
      endcase
    end
  end

  assign found = found_reg;

endmodule
