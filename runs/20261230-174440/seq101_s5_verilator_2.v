module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

    reg [2:0] state;
    reg found_reg;
    
    parameter S_IDLE = 3'b000;
    parameter S_1    = 3'b001;
    parameter S_10   = 3'b010;
    parameter S_MATCH= 3'b011;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            found_reg <= 1'b0;
        end
        else begin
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
                        state <= S_1; // Overlapping prefix '1'
                    else
                        state <= S_IDLE; 

                S_10:
                    if (in == 1'b1) begin
                        state <= S_MATCH;
                    end
                    else if (in == 1'b0) begin
                        state <= S_IDLE; // Sequence broken, reset to idle (last was 0, not 1)
                    end

                S_MATCH:
                    // We just matched. The last bit sampled was '1'.
                    // If next is '1': ...1,0,1,1 -> ends in '1'. State S_1.
                    // If next is '0': ...1,0,1,0 -> ends in '0', but suffix '1,0' matches prefix. State S_10.
                    if (in == 1'b1)
                        state <= S_1;
                    else
                        state <= S_10;
            endcase
            
            // Determine output based on current state transition logic
            // However, to avoid procedural assignment issues in combinational style or inside sequential block for wires:
            // We will assign found_reg here sequentially.
            
            if (state == S_MATCH)
                found_reg <= 1'b1;
            else
                found_reg <= 1'b0;
        end
    end

    assign found = found_reg;

endmodule
