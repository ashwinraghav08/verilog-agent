module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

    reg [2:0] state;
    
    // State encoding: 2'b00 = S0 (start), 2'b01 = S1 (seen '1'), 2'b10 = S2 (seen '1','0')
    // We need to track the last two bits effectively.
    // Let's use a simple shift register approach or state machine.
    // State 0: Initial/Reset state (no relevant history)
    // State 1: Last bit was '1'
    // State 2: Last two bits were '1','0'
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= 2'b00;
        else begin
            case (state)
                2'b00: 
                    if (in == 1'b1)
                        state <= 2'b01; // Saw '1'
                    else
                        state <= 2'b00; // Saw '0', stay reset
                    
                2'b01: 
                    if (in == 1'b1)
                        state <= 2'b01; // Saw '1', overwrite previous '1' (potential new start of 101)
                    else
                        state <= 2'b10; // Saw '0', now we have '1','0'
                        
                2'b10: 
                    if (in == 1'b1)
                        state <= 2'b00; // Match found! Reset to start. 
                                         // Note: The problem says "Right after each rising edge, found is 1".
                                         // It does not say we must reset the state machine immediately upon match 
                                         // if overlapping is allowed in a way that prevents re-detection.
                                         // However, for pattern 101:
                                         // If input is 10101:
                                         // t0: in=1 -> state S1 (history: 1)
                                         // t1: in=0 -> state S2 (history: 1,0)
                                         // t2: in=1 -> Match! Found=1. What is new history?
                                         //      The last two bits are now '0','1'. This looks like start of '01' which is not a prefix of '101'.
                                         //      Actually, after 101, the suffix is '1'. So next state should be S1.
                                         // Let's re-evaluate state transitions for overlapping.
                                         // Pattern: 1 -> 0 -> 1
                                         // State 0: {}
                                         // State 1: {1}
                                         // State 2: {1,0}
                                         // Transition from S2 on '1': Match! New suffix is '01'. Is '01' a prefix of '101'? No.
                                         // But wait, if we just saw '1', the last bit is '1'. So new state is S1.
                                         // Let's trace 10101:
                                         // t0: in=1 -> S1 (last: 1)
                                         // t1: in=0 -> S2 (last: 1,0)
                                         // t2: in=1 -> Match (found=1). Last two bits were 1,0. New input 1. 
                                         //      Sequence so far: ...101. The last bit is 1. The previous was 0. 
                                         //      We need to check if the new state can lead to a match.
                                         //      If we go to S2 (history 0,1), then next '0' gives 0,1,0 -> no match.
                                         //      If we go to S1 (history 1), then next '0' gives 1,0 -> S2, then '1' gives match.
                                         //      So after 101, if the sequence continues as 0,1, the match happens again.
                                         //      After 101, the last bit is 1. The state representing "last bit was 1" is S1.
                                         //      So transition S2 --(1)--> Match & go to S1? 
                                         //      Let's check: Input stream 1,0,1,0,1.
                                         //      t0 (in=1): S0->S1. Found=0.
                                         //      t1 (in=0): S1->S2. Found=0.
                                         //      t2 (in=1): S2->Match. Found=1. New state? Last bit is 1. So S1? 
                                         //           If we go to S1, history is effectively "last bit was 1".
                                         //      t3 (in=0): S1->S2. Found=0. History "1,0".
                                         //      t4 (in=1): S2->Match. Found=1. New state S1.
                                         //      This works for overlapping.
                                        
                        state <= 2'b01; // Match found, last bit is '1', so go to state representing "saw 1"
                    else
                        state <= 2'b00; // Saw '0' after '1','0'. History becomes empty (or just '0').
                                         // Since '0' is not a prefix of '101', we reset to S0.
            endcase
        end
    end

    assign found = (state == 2'b10) && in; 
    // Wait, the logic inside the case statement sets state for the NEXT cycle based on current inputs?
    // No, standard FSM: state is updated on clock edge. The output 'found' depends on the sequence ending at THIS clock edge.
    // If I update state at posedge clk, then `state` in the combinational logic or immediate assignment reflects the state AFTER processing `in`.
    // Let's refine the architecture to be clearer.
    
    // Revised approach:
    // Use a 3-bit shift register conceptually or explicit states.
    // State encoding:
    // 0: No match prefix (or just saw 0)
    // 1: Saw '1'
    // 2: Saw '1', '0'
    
    reg [2:0] state_reg;
    reg found_reg;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state_reg <= 3'b000;
            found_reg <= 1'b0;
        end else begin
            case (state_reg)
                3'b000: // State A: Start or saw '0'
                    if (in == 1'b1)
                        state_reg <= 3'b001; // Move to State B (saw '1')
                    else
                        state_reg <= 3'b000; // Stay at A
                    
                3'b001: // State B: Saw '1'
                    if (in == 1'b1)
                        state_reg <= 3'b001; // Overlap: saw '1', '1'. Last bit is '1'. Still State B.
                    else
                        state_reg <= 3'b010; // Move to State C (saw '1', '0')
                        
                3'b010: // State C: Saw '1', '0'
                    if (in == 1'b1)
                        state_reg <= 3'b001; // Match found! Found=1. New last bit is '1'. Go to State B.
                    else
                        state_reg <= 3'b000; // Saw '0'. History broken. Go to State A.
            endcase
            
            // Determine output based on current input and previous state logic
            // If we are in State C (saw 1,0) AND current input is 1, then we just completed 1,0,1.
            if (state_reg == 3'b010 && in == 1'b1) begin
                found_reg <= 1'b1;
            end else begin
                // Check other conditions? 
                // Actually, the state update happens simultaneously with output determination in this style.
                // But wait, if I update state_reg first, then check it, I am checking the NEW state.
                // If new state is 001 (from 010 + 1), that means we matched.
                // So: if (next_state == 3'b001) found = 1? 
                // Let's trace 101 again.
                // t-1: state=000, in=1 -> next=001. Found? No, only saw '1'.
                // t0:  state=001, in=0 -> next=010. Found? No, only saw '1','0'.
                // t1:  state=010, in=1 -> next=001. Found? Yes! We completed the sequence.
                
                // So logic: if (next_state == 3'b001) found = 1; 
                // BUT, we must be careful not to trigger on the first '1'.
                // In the first step (000->001), next_state is 001. We don't want found=1.
                // So we need to distinguish between "becoming state B for the first time" vs "returning to state B after a match".
                
                // Better logic:
                // If current state is C (010) and input is 1, then found = 1, and next state becomes B (001).
                // If current state is A (000) and input is 1, found = 0, next state becomes B (001).
                
                if (state_reg == 3'b010 && in == 1'b1) begin
                    found_reg <= 1'b1;
                    state_reg <= 3'b001;
                end else if (state_reg == 3'b001 && in == 1'b1) begin
                    // Current is B, input is 1. Next is B. No match.
                    found_reg <= 1'b0;
                    state_reg <= 3'b001;
                end else if (state_reg == 3'b001 && in == 1'b0) begin
                    // Current is B, input is 0. Next is C. No match.
                    found_reg <= 1'b0;
                    state_reg <= 3'b010;
                end else if (state_reg == 3'b000) begin
                    // Current is A.
                    if (in == 1'b1) begin
                        found_reg <= 1'b0;
                        state_reg <= 3'b001;
                    end else begin
                        found_reg <= 1'b0;
                        state_reg <= 3'b000;
                    end
                end
            end
        end
    end

    assign found = found_reg;

endmodule
