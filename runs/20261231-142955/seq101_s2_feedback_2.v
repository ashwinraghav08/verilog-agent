module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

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
