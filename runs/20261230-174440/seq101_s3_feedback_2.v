module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding based on history of sampled bits (oldest to newest):
  // S_IDLE    : []
  // S_ONE     : [1]
  // S_ONE_ZERO: [1,0]
  // S_FOUND   : [1,0,1] (Match found)

  parameter S_IDLE = 3'd0;
  parameter S_ONE  = 3'd1;
  parameter S_ONE_ZERO = 3'd2;
  parameter S_FOUND = 3'd3;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= S_IDLE;
    else
      case (state)
        S_IDLE:
          if (in == 1'b1)
            state <= S_ONE;
          else
            state <= S_IDLE;
          
        S_ONE:
          if (in == 1'b0)
            state <= S_ONE_ZERO;
          else if (in == 1'b1)
            state <= S_ONE; // Overlapping: the new '1' becomes the start of a new potential pattern
          else
            state <= S_IDLE;

        S_ONE_ZERO:
          if (in == 1'b1)
            state <= S_FOUND; // Pattern "1,0,1" detected
          else
            state <= S_IDLE;

        S_FOUND:
          if (in == 1'b0)
            state <= S_ONE_ZERO; // Overlapping: "1,0,1,0" -> last two are "0,1", but wait...
            // Sequence so far: ... 1, 0, 1, 0
            // History needed for next match (which needs 1,0,1): we need the most recent '1'.
            // The current input is '0'. The previous was '1'.
            // So history is [..., 1, 0]. We have matched "1,0". Next we need a '1'.
            // Therefore, state should be S_ONE_ZERO? No.
            // Let's re-evaluate the sequence: 1, 0, 1, 0, 1
            // t=0: in=1 -> hist=[1] -> S_ONE
            // t=1: in=0 -> hist=[1,0] -> S_ONE_ZERO
            // t=2: in=1 -> hist=[1,0,1] -> Match! State becomes S_FOUND. Output found=1.
            // t=3: in=0 -> Sequence is 1,0,1,0. We need to check if we can start a new match.
            //       The last two bits are 1,0. So we have matched the prefix "1,0".
            //       State should become S_ONE_ZERO.
            // t=4: in=1 -> Sequence is 1,0,1,0,1. We have ...1,0 followed by 1.
            //       This completes the pattern. Match again.
            
            if (in == 1'b1)
              state <= S_ONE_ZERO; // Wait, logic check:
              // If we are in S_FOUND (history was 1,0,1), and input is 1:
              // New history: 1,0,1,1. Does this contain "1,0,1"? Yes, at the end? No.
              // Ends with 1,1. No match. Reset to S_IDLE? Or S_ONE?
              // If input is 1, the new last bit is 1. The bits before that are 1,0.
              // So we have "1,0" followed by "1". That forms "1,0,1".
              // So if state was S_FOUND and in==1, we found another match ending at this clock?
              // Let's trace carefully:
              // State S_FOUND means the previous 3 bits were 1,0,1.
              // Current input is 'in'.
              // The last 3 bits are (state_prev[0], state_prev[1], in).
              // If state_prev was S_FOUND (meaning prev 3 were 1,0,1), then the stream is ...x,1,0,1.
              // New stream: ..., x, 1, 0, 1, in.
              // Last 3 bits: 0, 1, in.
              // If in == 1, last 3 are 0,1,1 -> Not a match.
              // If in == 0, last 3 are 0,1,0 -> Not a match.
              // Wait, my state definition "S_FOUND" implies we just saw the match.
              // But the requirement is: "Right after each rising edge... found is 1 if the last three sampled bits ... were 1,0,1".
              
              // Let's re-trace the sequence 1,0,1,0,1 with a shift register approach or careful state machine.
              // t=0: in=1. Hist=[1]. State=S_ONE. Found=0.
              // t=1: in=0. Hist=[1,0]. State=S_ONE_ZERO. Found=0.
              // t=2: in=1. Hist=[1,0,1]. Match! State needs to update for future.
              //       What is the history for t=3? It is [0,1].
              //       This corresponds to having matched "1,0" (the first '1' and the '0').
              //       So next state should be S_ONE_ZERO.
              //       And Found=1.
              
              // Correct Logic:
              // State represents the length of the prefix matched so far that could lead to a match.
              // 0: No prefix (or broken). Needs '1'.
              // 1: Matched "1". Needs '0'.
              // 2: Matched "1,0". Needs '1'.
              
              // Transitions:
              // From 0: if in=1 -> go to 1. if in=0 -> stay 0.
              // From 1: if in=0 -> go to 2. if in=1 -> stay 1 (overlapping, e.g., 1,1,0... wait).
              //        If stream is 1,1: Hist=[1,1]. Prefix "1" is still there? Yes. So stay at 1.
              // From 2: if in=1 -> Match! Found=1. New history ends with "...1,0,1".
              //       We need to determine the new state based on the last two bits of the sequence ending here.
              //       Sequence so far: ... x, 1, 0. Input is 1. Total end: ..., 1, 0, 1.
              //       Last two bits are 0, 1. This matches the prefix "1,0" shifted? No.
              //       The pattern is 1,0,1.
              //       If we have matched 1,0 and see a 1, we complete it.
              //       What remains for future?
              //       The last bit is 1. The one before is 0.
              //       So the suffix "0,1" does NOT start with "1".
              //       The suffix "1" (just the current bit) starts with "1".
              //       So after matching 1,0,1, if the next input comes, we treat the current '1' as the potential start of a new pattern?
              //       Let's check 1,0,1,0,1.
              //       ... -> match at index 2 (bits 0,1,2). Found=1.
              //       Next is index 3 (in=0). Last bits: 0,1,0. Not match.
              //       But we need to check overlap. The sequence was 1,0,1.
              //       If next is 0: last two are 1,0. This is the prefix "1,0". So we go to state 2?
              //       Wait, if I just saw 1,0,1 and then get 0:
              //       Stream: ..., 1, 0, 1, 0.
              //       Last two: 1, 0. This matches the start of the pattern (1,0).
              //       So state should become 2? No, state 2 means we have matched "1,0".
              //       Yes. So if in=0 and prev was match, we go to state 2?
              //       Let's re-evaluate transition from State 2 (matched 1,0) on input 1.
              //       We get 1,0,1. Found=1.
              //       What is the status for the next step?
              //       The last bit is 1. Does it start the pattern? Yes.
              //       So we should go to State 1 (matched "1").
              
              // Let's refine states:
              // S0: Empty / broken.
              // S1: Have seen '1'. (History ends in 1)
              // S2: Have seen '1,0'. (History ends in 0, preceded by 1)
              
              // Transitions:
              // S0 --in=1--> S1
              // S0 --in=0--> S0
              
              // S1 --in=1--> S1 (Sequence 1,1 -> last is 1. Matches prefix "1")
              // S1 --in=0--> S2 (Sequence 1,0 -> matches prefix "1,0")
              
              // S2 --in=1--> MATCH! Found=1.
              //          New history ends in 1. Does it start the pattern? Yes.
              //          So next state is S1.
              //          (Sequence 1,0,1 -> last bit 1. Previous was 0. We have "1" at end.)
              
              // S2 --in=0--> Sequence 1,0,0. Last bits 0,0. No prefix match.
              //          Next state S0.
              
              // Let's verify 1,0,1,0,1:
              // t0: in=1. S0->S1. Found=0. Hist=[1]
              // t1: in=0. S1->S2. Found=0. Hist=[1,0]
              // t2: in=1. S2->MATCH. Found=1. Next state S1. Hist=[1,0,1] -> effective start "1".
              // t3: in=0. S1->S2. Found=0. Hist=[...,1,0].
              // t4: in=1. S2->MATCH. Found=1. Next state S1.
              
              // This logic holds for overlapping matches.
              
        default:
          state <= S0;
      endcase
    end
  end

  reg [2:0] next_state;
  assign found = (state == S2 && in == 1'b1);

  always @(posedge clk) begin
    if (!rst_n)
      state <= S0;
    else
      // Replicate logic inside edge triggered block to avoid combinational latch issues if case is incomplete
      case (state)
        S0:
          if (in == 1'b1)
            next_state <= S1;
          else
            next_state <= S0;
          
        S1:
          if (in == 1'b1)
            next_state <= S1;
          else if (in == 1'b0)
            next_state <= S2;
          
        S2:
          if (in == 1'b1)
            next_state <= S1; // Match found, keep the last '1' as potential start
          else if (in == 1'b0)
            next_state <= S0;
      endcase
    state <= next_state;
  end

endmodule
