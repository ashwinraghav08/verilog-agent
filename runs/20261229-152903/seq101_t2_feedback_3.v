module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

    reg [2:0] state;

    // State encoding:
    // S0: Initial state (no bits matched)
    // S1: Matched '1'
    // S2: Matched '1, 0'
    // S3: Matched '1, 0, 1' (Found state)

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= 3'd0;
        else begin
            case (state)
                3'd0: // No match yet
                    if (in == 1'b1)
                        state <= 3'd1;
                    else
                        state <= 3'd0;
                
                3'd1: // Matched '1'
                    if (in == 1'b0)
                        state <= 3'd2;
                    else
                        state <= 3'd1;
                
                3'd2: // Matched '1, 0'
                    if (in == 1'b1)
                        state <= 3'd3;
                    else
                        state <= 3'd0;
                
                3'd3: // Matched '1, 0, 1' -> Output found=1
                    found = 1'b1;
                    if (in == 1'b1)
                        state <= 3'd1; // Overlap: the last '1' is start of new pattern
                    else
                        state <= 3'd2; // Continue sequence '1, 0, 1, 0'
                
                default:
                    state <= 3'd0;
            endcase
        end
    end

endmodule
