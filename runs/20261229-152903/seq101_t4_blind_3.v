module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

    reg [2:0] state;
    parameter S_IDLE = 3'd0;
    parameter S_ONE = 3'd1;
    parameter S_ZERO = 3'd2;
    parameter S_MATCH = 3'd3; // Used as a temporary state after detecting '1' in '1,0,1' if followed by something else, but actually we need to handle overlap carefully.

    // Let's re-evaluate states for overlapping 101:
    // State 0 (S_IDLE): Expecting first '1'. If see '1', go to S_ONE. If see '0', stay in S_IDLE.
    // State 1 (S_ONE): Saw first '1'. Expecting '0'. If see '0', go to S_ZERO. If see '1', stay in S_ONE (because the new '1' could start a new pattern).
    // State 2 (S_ZERO): Saw '1','0'. Expecting '1'. If see '1', we have matched '1,0,1'. Go to a state that indicates match and allows overlap. 
    // Since it's overlapping, if we just saw '1' after '1,0', the sequence is ...1,0,1. The last bit is '1'. This '1' can be the start of the next pattern.
    // So from State 2 (just saw 1,0), if input is 1 -> Match! And next state should be S_ONE (since we just consumed a '1').
    // If input is 0 -> Sequence was 1,0,0. Next state: S_IDLE (expecting first 1).

    assign found = (state == 3'd2) && (in == 1'b1);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= S_IDLE;
        else begin
            case (state)
                S_IDLE: 
                    if (in == 1'b1)
                        state <= S_ONE;
                    else
                        state <= S_IDLE;
                
                S_ONE: 
                    if (in == 1'b0)
                        state <= S_ZERO;
                    else // in == 1
                        state <= S_ONE; // Overlap: the new '1' starts a potential new sequence
                
                S_ZERO: 
                    if (in == 1'b1)
                        state <= S_ONE; // Match found, and the last bit is '1', which can start next seq
                    else // in == 0
                        state <= S_IDLE; // Sequence broken

                default:
                    state <= S_IDLE;
            endcase
        end
    end

endmodule
