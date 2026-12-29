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
                3'd0:
                    if (in == 1'b1)
                        state <= 3'd1;
                    else
                        state <= 3'd0;
                
                3'd1:
                    if (in == 1'b0)
                        state <= 3'd2;
                    else
                        state <= 3'd1;
                
                3'd2:
                    if (in == 1'b1)
                        state <= 3'd3;
                    else
                        state <= 3'd0;
                
                3'd3:
                    found = 1'b1;
                    if (in == 1'b1)
                        state <= 3'd1;
                    else
                        state <= 3'd2;
                
                default:
                    state <= 3'd0;
            endcase
        end
    end

endmodule
