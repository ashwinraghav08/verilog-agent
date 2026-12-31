module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

    reg [2:0] state;
    parameter S_IDLE = 3'd0; // State after reset or if mismatch occurred
    parameter S_1    = 3'd1; // Last bit was '1'
    parameter S_0    = 3'd2; // Last two bits were '1', '0' (matched prefix)
    parameter S_MATCH= 3'd3; // Last three bits were '1', '0', '1'

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= S_IDLE;
        else begin
            case (state)
                S_IDLE: 
                    if (in == 1'b1)
                        state <= S_1;
                    else
                        state <= S_IDLE;

                S_1: 
                    if (in == 1'b0)
                        state <= S_0;
                    else if (in == 1'b1)
                        state <= S_1; // Overlap: keep the last '1'
                    
                S_0: 
                    if (in == 1'b1)
                        state <= S_MATCH;
                    else
                        state <= S_IDLE;

                S_MATCH: 
                    if (in == 1'b0)
                        state <= S_IDLE;
                    else
                        state <= S_1; // Overlap: the current '1' could be start of next sequence
            endcase
        end
    end

    assign found = (state == S_MATCH);

endmodule
