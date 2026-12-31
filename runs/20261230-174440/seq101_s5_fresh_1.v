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
                        state <= S_IDLE; // Should not happen for binary input but safety

                S_10:
                    if (in == 1'b1) begin
                        state <= S_MATCH;
                        found = 1'b1;
                    end
                    else if (in == 1'b0)
                        state <= S_IDLE;
                    else
                        state <= S_IDLE;

                S_MATCH:
                    // After matching 1,0,1, the last bit was '1'.
                    // If next is '0', we transition to S_1 (overlapping potential? No, 1,0,1,0 -> ends in 0)
                    // Wait, logic check:
                    // Pattern: 1, 0, 1.
                    // State S_MATCH means we just saw the sequence ending in ...1,0,1.
                    // The last bit sampled is '1'.
                    // If next input is '1': Sequence becomes ...,1,0,1,1. The last three are 0,1,1 (No match). Next state should be S_1 (saw a 1).
                    // If next input is '0': Sequence becomes ...,1,0,1,0. The last three are 1,0,1 (Match!). So found=1 and next state S_10?
                    // Let's re-evaluate the state machine logic based on "last three sampled bits".
                    
                    // Actually, a simpler FSM approach:
                    // State represents the progress of the sequence so far.
                    // 0: Nothing (or ended with ...0)
                    // 1: Saw '1'
                    // 2: Saw '1','0'
                    // 3: Matched '1','0','1'
                    
                    // Transition logic for pattern 1,0,1:
                    // From 0: input 1 -> go to 1. input 0 -> stay 0.
                    // From 1: input 0 -> go to 2. input 1 -> stay 1 (overlapping prefix 1).
                    // From 2: input 1 -> go to 3 (Match!). output 1. 
                    //       If we match, the last bit is 1. The sequence ends with 1.
                    //       Does it allow overlap like 1,0,1,0,1?
                    //       Trace: 1->(state 1)->0->(state 2)->1->(Match, state 3).
                    //       Next bit '0': From state 3 (last was 1), input 0. Sequence ...1,0,1,0. Last three 1,0,1? No, last three are 0,1,0. 
                    //       Wait, "last three sampled bits".
                    //       If input stream is 1,0,1,0,1.
                    //       t=0: in=1. Hist: 1. Last3: X,X,1. No. State: saw '1'.
                    //       t=1: in=0. Hist: 1,0. Last3: X,1,0. No. State: saw '1','0'.
                    //       t=2: in=1. Hist: 1,0,1. Last3: 1,0,1. Match! found=1.
                    //       Now we have seen ...1,0,1. The current last bit is '1'.
                    //       t=3: in=0. Hist: 1,0,1,0. Last3: 0,1,0. No match. But we need to track the '0' for future.
                    //       Actually, after matching 1,0,1, if next is 0, we have ...1,0,1,0. The suffix "1,0" matches the prefix of our pattern.
                    //       So if input is 0, we should go to state representing "saw 1,0".
                    //       If input is 1, we saw ...1,0,1,1. Last3: 0,1,1. No match. But suffix "1" matches prefix. Go to "saw 1".
                    
                    if (in == 1'b1) begin
                        state <= S_1; // Sequence ends in 1, which is start of pattern
                        found = 1'b0;
                    end
                    else if (in == 1'b0) begin
                        state <= S_10; // Sequence ends in ...1,0. Which is prefix of pattern.
                        found = 1'b0;
                    end
                
                default:
                    state <= S_IDLE;
            endcase
        end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            found <= 1'b0;
        else
            case (state)
                S_MATCH:
                    found <= 1'b1;
                default:
                    found <= 1'b0;
            endcase
    end

endmodule
