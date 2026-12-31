module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

    reg [2:0] state; // 3 bits can represent states 0,1,2,3,4 but we only need up to 3 for the pattern detection logic if implemented as a counter, or explicit states. Let's use explicit states for clarity: S_IDLE, S_SAW_1, S_SAW_10, S_FOUND (which is also state after finding 101).
    // Actually, since overlapping is allowed and we need to detect "101", the state machine needs to remember the suffix of the match.
    // State 0: No relevant history (or last was not 1) -> expects 1
    // State 1: Last bit was 1 -> expects 0
    // State 2: Last two bits were 1,0 -> expects 1
    // State 3: Just found a match (1,0,1). Next expected depends on the new bit.
    
    // Let's refine states:
    // S0: Initial state, or state where we are looking for the first '1'.
    // S1: We have seen a '1'. Now looking for '0'.
    // S2: We have seen '1', '0'. Now looking for '1'.
    
    // Transition logic:
    // If in=1 and state==S0 -> next_state=S1. Output found = 0.
    // If in=0 and state==S1 -> next_state=S2. Output found = 0.
    // If in=1 and state==S2 -> next_state=S3 (Match detected!). Output found = 1.
    // What happens after a match?
    // The pattern is 1,0,1. If we just matched this, the last bit was '1'. 
    // Does this '1' start a new potential sequence? Yes, because the pattern starts with '1'.
    // So if we are in S3 (meaning we just saw the final '1'), and the input is '1', it could be the start of the next sequence.
    // If input is '0', it breaks the sequence, going back to S0? No, wait.
    // Let's trace: Sequence ... 1, 0, 1, 0, 1
    // Time t-2: in=1 (State becomes S1)
    // Time t-1: in=0 (State becomes S2)
    // Time t:   in=1 (Match! Output found=1. State should become what? We just saw a '1'. This '1' can be the start of the next '1,0,1'. So next state is S1).
    
    // Re-evaluating states based on "last bit seen":
    // State 0: The most recent significant history does not allow us to start or continue. (e.g., last was 0, or reset). Looking for '1'.
    // State 1: Last bit was '1'. Looking for '0'.
    // State 2: Last two bits were '1', '0'. Looking for '1'.
    
    // Transitions:
    // Current: S0. Input: 0 -> Next: S0. Found: 0.
    // Current: S0. Input: 1 -> Next: S1. Found: 0.
    // Current: S1. Input: 0 -> Next: S2. Found: 0.
    // Current: S1. Input: 1 -> Next: S1 (Sequence broken, but we still have a '1'). Found: 0.
    // Current: S2. Input: 1 -> Next: S1 (Match found! The last bit is '1', which is the start of new sequence). Found: 1.
    // Current: S2. Input: 0 -> Next: S0 (Sequence broken). Found: 0.

    reg [1:0] state; 
    parameter S0 = 2'd0;
    parameter S1 = 2'd1;
    parameter S2 = 2'd2;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= S0;
        else begin
            case (state)
                S0: if (in == 1'b1)
                        state <= S1;
                     else
                        state <= S0;
                
                S1: if (in == 1'b0)
                        state <= S2;
                     else if (in == 1'b1)
                        state <= S1; // Overlap handling: 1->1 means we keep the last 1
                    
                S2: if (in == 1'b1)
                        state <= S1; // Match found, reset to looking for first 1 (which is the current bit)
                     else
                        state <= S0;
            endcase
        end
    end

    assign found = (state == S2 && in == 1'b1);

endmodule
