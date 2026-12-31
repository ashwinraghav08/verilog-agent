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
        if (!rst_n) begin
            state <= S_IDLE;
            found_reg <= 1'b0;
        end
        else begin
            // State Machine Logic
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
                        state <= S_IDLE; // Pattern broken
                    else
                        state <= S_IDLE;

                S_MATCH:
                    if (in == 1'b1) begin
                        state <= S_1; // Overlap: "1011" -> last '1' starts new pattern
                    end
                    else if (in == 1'b0) begin
                        state <= S_10; // Overlap: "1010" -> "10" is prefix of "101"
                    end
                    else
                        state <= S_IDLE;
            endcase

            // Output Logic: Set found based on CURRENT state after the edge
            if (state == S_MATCH)
                found_reg <= 1'b1;
            else
                found_reg <= 1'b0;
        end
    end

    assign found = found_reg;

endmodule
