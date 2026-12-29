module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

    reg [2:0] state;

    // State encoding:
    // S0 = 000 (initial/reset state)
    // S1 = 001 (matched '1')
    // S2 = 010 (matched '1, 0')
    // S3 = 011 (matched '1, 0, 1' -> found=1)

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= 3'b000;
        else
            case (state)
                3'b000: // S0
                    if (in == 1'b1)
                        state <= 3'b001;
                    else
                        state <= 3'b000;
                    found <= 1'b0;

                3'b001: // S1 (last was '1')
                    if (in == 1'b0)
                        state <= 3'b010;
                    else if (in == 1'b1)
                        state <= 3'b001; // Overlapping match for the second '1' in "1,1" doesn't reset to S2
                    found <= 1'b0;

                3'b010: // S2 (last was '1, 0')
                    if (in == 1'b1)
                        state <= 3'b011; // Match complete
                    else
                        state <= 3'b000; // Reset to start
                    found <= 1'b0;

                3'b011: // S3 (last was '1, 0, 1') -> Found!
                    if (in == 1'b0)
                        state <= 3'b010; // Continue searching for next pattern starting with '0' -> wait, no. 
                                          // After "1,0,1", if next is '0', sequence becomes "0,1,0". 
                                          // The last bit is '0'. We need to check if the new last two bits form a prefix.
                                          // Actually, let's re-evaluate transitions carefully.
                    else // in == 1'b1
                        state <= 3'b001; // Sequence: 1,0,1,1 -> last three are 0,1,1? No.
                                         // Last three sampled: ... x, 1, 1. 
                                         // Wait, the requirement is "last three sampled bits... were 1,0,1".
                                         // If we have 1,0,1,1:
                                         // Time T-2: 1
                                         // Time T-1: 0
                                         // Time T: 1 -> Match found at T.
                                         // Time T+1: 1
                                         // New window: T-1 (0), T (1), T+1 (1) -> Not a match.
                                         // Previous window was valid. Does the new state allow detecting future matches?
                                         // If input stream is 1,0,1,0,1.
                                         // T0: 1 -> S1
                                         // T1: 0 -> S2
                                         // T2: 1 -> S3 (found=1). Next state?
                                         //    Stream so far: 1,0,1.
                                         //    If next is 0: Stream becomes 1,0,1,0. Last three: 0,1,0. No match. State should be S0? 
                                         //       Wait, if we see 0 after 1,0,1, the last bit is 0. The sequence ends in 0.
                                         //       We need to start looking for '1'. So state goes to S0? 
                                         //       But what if the stream was 1,0,1,0,1? 
                                         //       At T2 (end of 1,0,1), we are at S3.
                                         //       At T3 (input 0): Last three bits are 0,1,0. Not a match.
                                         //          However, the suffix '0' is not a prefix of '1'. So we go to S0.
                                         //       At T4 (input 1): From S0, input 1 -> S1.
                                         //          Last three: 1,0,1. Match found at T4.
                                         //    If next is 1 after 1,0,1: Stream becomes 1,0,1,1.
                                         //       Last three: 0,1,1. Not a match.
                                         //       The suffix '1' IS a prefix of the pattern '1'. So we should go to S1.
                                         //    Therefore:
                                         //       If in==0 -> state <= 3'b000 (S0)
                                         //       If in==1 -> state <= 3'b001 (S1)
                    found <= 1'b1;
                endcase
            end
        end

endmodule
