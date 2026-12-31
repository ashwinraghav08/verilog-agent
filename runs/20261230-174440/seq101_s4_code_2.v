module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

    reg [2:0] state;

    // State encoding:
    // 3'b000: S_IDLE (start)
    // 3'b001: S_1   (seen '1')
    // 3'b010: S_10  (seen '1','0')
    // 3'b011: S_101 (seen '1','0','1' -> match found)

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= 3'b000;
        end else begin
            case (state)
                3'b000: // S_IDLE
                    if (in == 1'b1)
                        state <= 3'b001;
                    else
                        state <= 3'b000;

                3'b001: // S_1
                    if (in == 1'b0)
                        state <= 3'b010;
                    else if (in == 1'b1)
                        state <= 3'b001; // Overlap: keep seeing '1'

                3'b010: // S_10
                    if (in == 1'b1)
                        state <= 3'b011; // Sequence complete
                    else if (in == 1'b0)
                        state <= 3'b000; // Reset on second '0'

                3'b011: // S_101 (Match detected)
                    if (in == 1'b0)
                        state <= 3'b010; // Overlap: start new sequence '1','0' from the previous '0'? No.
                                         // Pattern is 1,0,1. If current bit is 0, we have ...1,0,1,0.
                                         // The last two bits are 1,0. So next state should be S_10.
                        state <= 3'b010; 
                    else if (in == 1'b1)
                        state <= 3'b001; // Overlap: ...1,0,1,1. Last bit is 1. Next state S_1.
                        state <= 3'b001;
            endcase

            // Output logic: found is 1 if current state is S_101 (regardless of next state calculation in the same block? 
            // Actually, standard FSM outputs are combinational based on current state.
            // However, the problem says "Right after each rising edge... found is 1 if the last three sampled bits... were 1,0,1".
            // If we update state to S_101 at the end of the clock cycle based on input 'in', then outputting based on state works.
            
            // Let's refine: The state transition happens based on 'in'. 
            // If we arrive in state S_10 and read '1', we go to S_101. At this moment, we have matched 1,0,1.
            // So found should be driven by whether the NEW state is S_101 OR if we are staying in it?
            // No, simpler approach: Calculate next_state, then output found based on next_state being the 'match' state.
            
            // Re-evaluating logic flow inside always block for clarity and correctness:
            // We need to determine the sequence of bits ending at this clock edge.
            // Let's use a direct logic derivation or corrected state machine.

            // Corrected Logic Approach:
            // State 0 (Idle): No relevant history.
            // State 1 (S1): Last bit was 1.
            // State 2 (S10): Last two bits were 1,0.
            // State 3 (S101): Last three bits were 1,0,1. This is the match state.

            // Transitions:
            // From Idle (0): if in=1 -> go to 1; else stay 0.
            // From S1 (1): if in=0 -> go to 2; if in=1 -> stay 1 (overlap).
            // From S10 (2): if in=1 -> go to 3 (Match); if in=0 -> go to 0 (Sequence broken).
            // From S101 (3): 
            //    if in=1: Sequence is ...1,0,1,1. Last three are 0,1,1? No. Last three sampled: 0,1,1. Not match.
            //              But wait, "last three sampled bits".
            //              Input stream: 1, 0, 1, 1.
            //              Time T: sampled 1. History: {1}. State S1.
            //              Time T+1: sampled 0. History: {1,0}. State S10.
            //              Time T+2: sampled 1. History: {1,0,1}. Match! Found=1. Next history for T+3 will be {0,1,?}.
            //                     If next bit is 1: Stream ...1,0,1,1. Last three: 0,1,1. Not match.
            //                     But we need to prepare for future. The last '1' in the stream could start a new sequence.
            //                     So from S101 (having seen 1,0,1), if next input is 1, the history becomes 0,1,1? No.
            //                     History is a sliding window of size 3.
            //                     Current state represents the progress towards the pattern.
            //                     If we are in S101 (pattern matched), and new bit 'in' arrives:
            //                     New window = [second_last, last, in].
            //                     Old window was [last_2, last_1, last_3=1]. Pattern 1,0,1.
            //                     If in=0: New window is 1,1,0? No.
            //                     Let's trace carefully.
            //                     Stream: 1, 0, 1.
            //                     t0: in=1. Window=[?, ?, 1]. Progress=1. State=S1. Found=0.
            //                     t1: in=0. Window=[?, 1, 0]. Progress=10. State=S10. Found=0.
            //                     t2: in=1. Window=[1, 0, 1]. Match! Found=1. 
            //                          What is the new state for t3?
            //                          The "last three sampled bits" at t3 will be [0, 1, next_bit].
            //                          Does the sequence overlap such that we are partially matched?
            //                          Pattern: 1, 0, 1.
            //                          If current is 1,0,1 and next is 0: Stream ...1,0,1,0. Last three: 0,1,0. No match prefix.
            //                             Wait, last three of 1,0,1,0 are 0,1,0. 
            //                             Prefixes of 1,0,1: "1", "1,0".
            //                             Does "0,1,0" contain a prefix? No. So go to Idle (S_IDLE)? 
            //                             Actually, the last bit is 0. The sequence so far ends in 0. 
            //                             If we see 1 next, we have ...0,1. That's not a start of 1,0,1.
            //                             So if input is 0, state becomes S_IDLE? Or S_1?
            //                             Let's re-read: "last three sampled bits".
            //                             If stream is 1,0,1,0. Last three: 0,1,0. Not 1,0,1.
            //                             Is there a partial match? No. So reset to S_IDLE?
            //                             Wait, what if stream is 1,0,1,1?
            //                             Last three: 0,1,1. Not 1,0,1.
            //                             Partial match? Ends in 1. Prefix of 1,0,1 is "1". So state S_1.
            //                             
            //                         Let's re-evaluate transition from S101 (state after matching 1,0,1):
            //                         Case A: Input is 0. Stream ...1,0,1,0. Last three: 0,1,0.
            //                                     Does "0,1,0" start with "1"? No. So reset to S_IDLE (3'b000).
            //                         Case B: Input is 1. Stream ...1,0,1,1. Last three: 0,1,1.
            //                                     Does "0,1,1" start with "1"? Yes. So go to S_1 (3'b001).
            
            // Revised State Machine Logic:
            // State 0 (000): Idle.
            // State 1 (001): Seen '1'.
            // State 2 (010): Seen '1','0'.
            // State 3 (011): Seen '1','0','1' (Match).

            always @(posedge clk or negedge rst_n) begin
                if (!rst_n)
                    state <= 3'b000;
                else
                    case (state)
                        3'b000: // Idle
                            if (in == 1'b1) state <= 3'b001;
                            else               state <= 3'b000;
                        
                        3'b001: // Seen '1'
                            if (in == 1'b0) state <= 3'b010;
                            else              state <= 3'b001; // Overlap on '1'
                        
                        3'b010: // Seen '1','0'
                            if (in == 1'b1) state <= 3'b011; // Match!
                            else              state <= 3'b000; // Reset on second '0'
                        
                        3'b011: // Matched '1','0','1'
                            if (in == 1'b0) state <= 3'b000; // Last three become X,1,0. No prefix match.
                            else              state <= 3'b001; // Last three become X,X,1. Prefix "1" matches.
                    endcase
            end

            assign found = (state == 3'b011);

        endmodule
