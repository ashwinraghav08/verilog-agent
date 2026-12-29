module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

    reg [2:0] state;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= 3'd0;
        else begin
            case (state)
                0:
                    if (in == 1'b1)
                        state <= 1;
                    else
                        state <= 0;
                
                1:
                    if (in == 1'b0)
                        state <= 2;
                    else
                        state <= 1;
                
                2:
                    if (in == 1'b1)
                        state <= 3;
                    else
                        state <= 0;
                
                3:
                    found = 1'b1;
                    if (in == 1'b1)
                        state <= 1;
                    else
                        state <= 2;
                
                default:
                    state <= 0;
            endcase
        end
    end

endmodule
