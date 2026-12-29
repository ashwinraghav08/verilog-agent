module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

    reg [2:0] state;

    // State encoding:
    // S0 = 000: Initial/Reset state (no bits matched)
    // S1 = 001: Last bit was '1'
    // S2 = 010: Last two bits were '1', '0'
    // S3 = 011: Match found ('1', '0', '1')

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= 3'd0;
        else begin
            case (state)
                3'd0: begin
                    if (in == 1'b1)
                        state <= 3'd1;
                    else
                        state <= 3'd0;
                end
                3'd1: begin
                    if (in == 1'b0)
                        state <= 3'd2;
                    else if (in == 1'b1)
                        state <= 3'd1; // Overlapping '1' keeps us in S1
                    else
                        state <= 3'd0;
                end
                3'd2: begin
                    if (in == 1'b1)
                        state <= 3'd3; // Match found
                    else if (in == 1'b0)
                        state <= 3'd2; // Stays in S2 for '1,0,0'
                    else
                        state <= 3'd0;
                end
                3'd3: begin
                    found <= 1'b1;
                    if (in == 1'b1)
                        state <= 3'd1; // Overlapping match: last bit is '1'
                    else if (in == 1'b0)
                        state <= 3'd2; // Sequence becomes '0,1,0' -> S2
                    else
                        state <= 3'd0;
                end
                default: state <= 3'd0;
            endcase
        end
    end

endmodule
