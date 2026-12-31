module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

    reg [2:0] state;

    // State encoding:
    // 3'b000: S_IDLE (start)
    // 3'b001: S_1   (seen '1')
    // 3'b010: S_10  (seen '1','0')
    // 3'b011: S_101 (seen '1','0','1' -> match found)

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= 3'b000;
        end else begin
            case (state)
                3'b000: // S_IDLE
                    if (in == 1'b1)
                        state <= 3'b001;
                    else
                        state <= 3'b000;

                3'b001: // S_1
                    if (in == 1'b0)
                        state <= 3'b010;
                    else if (in == 1'b1)
                        state <= 3'b001; // Overlap: keep seeing '1'

                3'b010: // S_10
                    if (in == 1'b1)
                        state <= 3'b011; // Sequence complete
                    else if (in == 1'b0)
                        state <= 3'b000; // Reset on second '0'

                3'b011: // S_101 (Match detected previously)
                    if (in == 1'b0)
                        state <= 3'b000; // Sequence broken: ...1,0,1,0. Last three: 0,1,0. No prefix match.
                    else if (in == 1'b1)
                        state <= 3'b001; // Overlap: ...1,0,1,1. Last three: 0,1,1. Prefix "1" matches.
            endcase
        end

        assign found = (state == 3'b011);

    endmodule
