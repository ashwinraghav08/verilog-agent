module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

    reg [2:0] state;
    
    // State encoding representing the length of the matched prefix of "101"
    parameter S_IDLE = 3'b000; // Matched nothing (or last bit was 0)
    parameter S_1    = 3'b001; // Matched "1"
    parameter S_10   = 3'b010; // Matched "10"
    
    reg found;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            found <= 1'b0;
        end
        else begin
            case (state)
                S_IDLE:
                    if (in == 1'b1)
                        state <= S_1;
                    else
                        state <= S_IDLE;

                S_1: // Previous bit was '1'
                    if (in == 1'b0)
                        state <= S_10;
                    else if (in == 1'b1)
                        state <= S_1; // Overlap: "11" -> last bit is '1', keeps prefix "1"
                    else
                        begin
                            state <= S_IDLE;
                        end

                S_10: // Previous bits were "10"
                    if (in == 1'b1) begin
                        state <= S_IDLE; // Match found! Sequence was 1,0,1. Last bit is '1'.
                                         // Next potential pattern starts from this new '1'.
                                         // So we transition to S_1 for the next cycle's logic.
                                         // Note: The requirement says "Right after each rising edge...".
                                         // If we are in S_10 and see a 1, we have detected 101.
                                         // The current state becomes effectively S_1 (matched prefix "1").
                        found <= 1'b1;
                    end
                    else if (in == 1'b0) begin
                        state <= S_IDLE;
                        found <= 1'b0;
                    end
                    else begin
                        // Should not happen for single bit input, but safety check
                        state <= S_IDLE;
                        found <= 1'b0;
                    end

                default:
                    state <= S_IDLE;
                    found <= 1'b0;
            endcase
        end
    end

endmodule
