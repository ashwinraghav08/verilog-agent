module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

    reg [2:0] state;
    
    // State encoding: represents the longest prefix of "101" matched so far
    parameter S_IDLE = 3'b000; // No match or mismatch (last bit was 0, effectively)
    parameter S_1    = 3'b001; // Matched "1"
    parameter S_10   = 3'b010; // Matched "10"
    parameter S_MATCH= 3'b011; // Just matched "101"

    reg found_reg;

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

                S_1: // Previous was '1'
                    if (in == 1'b0)
                        state <= S_10;
                    else if (in == 1'b1)
                        state <= S_1; // Overlap: "11" -> last bit is '1', which starts the pattern
                    else
                        state <= S_IDLE;

                S_10: // Previous was '1','0'
                    if (in == 1'b1) begin
                        state <= S_MATCH;
                        found_reg = 1'b1;
                    end
                    else if (in == 1'b0) begin
                        state <= S_IDLE;
                        found_reg = 1'b0;
                    end
                    else
                        state <= S_IDLE;

                S_MATCH: // Just matched '1','0','1'. Last bit is '1'.
                    // The sequence ends with ...1,0,1.
                    // If next input is '1': Sequence becomes ...1,0,1,1. Last three are 0,1,1 (No match). 
                    // But the last bit '1' starts a new potential pattern. So go to S_1.
                    if (in == 1'b1) begin
                        state <= S_1;
                        found_reg = 1'b0;
                    end
                    else if (in == 1'b0) begin
                        // Sequence becomes ...1,0,1,0. Last three are 1,0,1. Match!
                        // The suffix "1,0" matches the prefix of "101". So we go to S_10.
                        state <= S_10;
                        found_reg = 1'b1;
                    end
                    else
                        begin
                            state <= S_IDLE;
                            found_reg = 1'b0;
                        end
            endcase
        end

        // Output register to handle combinational logic inside the FSM safely if needed, 
        // though in this FSM structure we can also just assign directly. 
        // However, since 'found' needs to reflect the state *after* the rising edge sampling:
        always @(posedge clk or negedge rst_n) begin
            if (!rst_n)
                found <= 1'b0;
            else
                found <= found_reg;
        end

    endmodule
