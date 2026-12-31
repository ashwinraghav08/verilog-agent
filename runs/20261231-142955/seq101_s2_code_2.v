module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

    reg [2:0] state;
    parameter S_IDLE = 3'd0; // Last relevant bit was not '1' (looking for first '1')
    parameter S_SAW_1 = 3'd1; // Last bit was '1' (looking for '0')
    parameter S_SAW_10 = 3'd2; // Last two bits were '1','0' (looking for final '1')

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
                    else // in == 1'b1, sequence broken but we have a new '1'
                        state <= S_SAW_1;

                S_SAW_10:
                    if (in == 1'b1) begin
                        state <= S_SAW_1; // Match detected! The current '1' becomes the start of next potential match.
                        // Output will be asserted by logic below, but state transition is key for overlapping.
                    end
                    else // in == 1'b0, sequence broken
                        state <= S_IDLE;
            endcase
        end
    end

    assign found = (state == S_SAW_10 && in == 1'b1);

endmodule
