module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

    reg [2:0] state;

    // State encoding:
    // 3'b000: S_IDLE
    // 3'b001: S_1   (seen '1')
    // 3'b010: S_10  (seen '1','0')
    // 3'b011: S_101 (match detected)

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= 3'd0;
            found <= 1'b0;
        end else begin
            case (state)
                3'd0: // S_IDLE
                    if (in == 1'b1)
                        state <= 3'd1;
                    else
                        state <= 3'd0;
                    found    <= 1'b0;

                3'd1: // S_1
                    if (in == 1'b0)
                        state <= 3'd2;
                    else if (in == 1'b1)
                        state <= 3'd1; // Overlap
                    found    <= 1'b0;

                3'd2: // S_10
                    if (in == 1'b1)
                        state <= 3'd3;
                    else if (in == 1'b0)
                        state <= 3'd0; // Reset to idle on second '0'
                    found    <= 1'b0;

                3'd3: // S_101 (Match detected)
                    found    <= 1'b1;
                    if (in == 1'b1)
                        state <= 3'd1; // Overlap
                    else if (in == 1'b0)
                        state <= 3'd2; // Continue pattern '1','0','0' -> seen '1','0'
                    else begin
                        state <= 3'd0;
                        found    <= 1'b0;
                    end
            endcase
        end
    end

endmodule
