module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

    reg [2:0] state;
    parameter S_IDLE = 3'd0; // Waiting for the first '1' of "1,0,1"
    parameter S_SAW_1 = 3'd1; // Saw '1', waiting for '0'
    parameter S_SAW_10 = 3'd2; // Saw '1','0', waiting for final '1'

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= S_IDLE;
        else begin
            case (state)
                S_IDLE: 
                    if (in == 1'b1)
                        state <= S_SAW_1;
                    else
                        state <= S_IDLE;

                S_SAW_1:
                    if (in == 1'b0)
                        state <= S_SAW_10;
                    else // in == 1'b1, reset to start of sequence since we need '0' next
                        state <= S_SAW_1;

                S_SAW_10:
                    if (in == 1'b1) begin
                        found = 1'b1; // Match detected!
                        state <= S_SAW_1; // Overlapping: the current '1' starts a new potential sequence
                    end
                    else // in == 1'b0, sequence broken
                        state <= S_IDLE;
            endcase
        end
    end

endmodule
