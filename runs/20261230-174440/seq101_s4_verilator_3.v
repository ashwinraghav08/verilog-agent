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
                3'b000: // S_IDLE
                    if (in == 1'b1)
                        state <= 3'b001;

                3'b001: // S_1
                    if (in == 1'b0)
                        state <= 3'b010;
                    else if (in == 1'b1)
                        state <= 3'b001;

                3'b010: // S_10
                    if (in == 1'b1)
                        state <= 3'b011;
                    else if (in == 1'b0)
                        state <= 3'b000;

                3'b011: // S_101 (Match detected)
                    if (in == 1'b1)
                        state <= 3'b001; // Overlap
                    else if (in == 1'b0)
                        state <= 3'b010;

                default:
                    state <= 3'b000;
            endcase
        end
    end

endmodule
