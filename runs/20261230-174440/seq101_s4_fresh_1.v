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
            found <= 1'b0;
        end else begin
            case (state)
                3'b000: // S_IDLE
                    if (in == 1'b1)
                        state <= 3'b001;
                    found    <= 1'b0;

                3'b001: // S_1
                    if (in == 1'b0)
                        state <= 3'b010;
                    else if (in == 1'b1)
                        state <= 3'b001; // Overlap: second '1' starts new sequence
                    found    <= 1'b0;

                3'b010: // S_10
                    if (in == 1'b1)
                        state <= 3'b011;
                    else if (in == 1'b0)
                        state <= 3'b000; // Reset to idle on second '0'
                    found    <= 1'b0;

                3'b011: // S_101 (Match detected)
                    found    <= 1'b1;
                    if (in == 1'b1)
                        state <= 3'b001; // Overlap: the last '1' could start next sequence
                    else if (in == 1'b0)
                        state <= 3'b010; // Continue pattern: '1','0','0' -> seen '1','0'
                    else begin
                        // Should not happen for single bit input, but safe fallback
                        state <= 3'b000;
                    end
            endcase
        end
    end

endmodule
