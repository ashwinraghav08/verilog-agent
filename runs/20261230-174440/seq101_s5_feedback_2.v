module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

    reg [2:0] state;
    parameter S_IDLE = 3'b000;
    parameter S_1    = 3'b001;
    parameter S_10   = 3'b010;
    parameter S_MATCH= 3'b011;

    reg found_reg;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= S_IDLE;
        else
            case (state)
                S_IDLE:
                    if (in == 1'b1)
                        state <= S_1;
                    else
                        state <= S_IDLE;

                S_1:
                    if (in == 1'b0)
                        state <= S_10;
                    else if (in == 1'b1)
                        state <= S_1;
                    else
                        state <= S_IDLE;

                S_10:
                    if (in == 1'b1) begin
                        state <= S_MATCH;
                    end
                    else if (in == 1'b0)
                        state <= S_IDLE;
                    else
                        state <= S_IDLE;

                S_MATCH:
                    if (in == 1'b1) begin
                        state <= S_1; // Overlap potential: ends with '1'
                    end
                    else if (in == 1'b0) begin
                        state <= S_10; // Overlap potential: ends with '1,0'
                    end
                    else
                        state <= S_IDLE;
            endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            found_reg <= 1'b0;
        else
            case (state)
                S_MATCH:
                    found_reg <= 1'b1;
                default:
                    found_reg <= 1'b0;
            endcase
    end

    assign found = found_reg;

endmodule
