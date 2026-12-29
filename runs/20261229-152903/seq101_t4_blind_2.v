module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;

  // State encoding: 3 bits to represent the history of last 3 bits
  // We map the sequence directly: 
  // 0: "000" (initial/reset)
  // 1: "100" (saw '1')
  // 2: "101" (saw '1', then '0' -> match found here, but we continue for overlap)
  // Actually, let's use a counter-based approach or direct state machine.
  // Let's define states based on progress in the sequence "101".
  // S0: Initial/Reset (matched nothing relevant recently)
  // S1: Matched '1'
  // S2: Matched '10'
  
  reg [1:0] state;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 2'b00;
      found <= 1'b0;
    end else begin
      case (state)
        2'b00: begin // Initial state or reset
          if (in == 1'b1)
            state <= 2'b01; // Saw '1'
          else
            state <= 2'b00; // Saw '0', stay in initial
          found <= 1'b0;
        end
        
        2'b01: begin // Saw '1'
          if (in == 1'b0)
            state <= 2'b10; // Saw '10'
          else if (in == 1'b1)
            state <= 2'b01; // Saw '11', stay in '1' state (greedy match for first bit)
          else
            state <= 2'b00; // Should not happen if input is binary, but safety: reset
          found <= 1'b0;
        end
        
        2'b10: begin // Saw '10'
          if (in == 1'b1)
            state <= 2'b01; // Matched '101'. Found=1. Next state is '1' for overlap.
          else
            state <= 2'b00; // Saw '100', reset sequence
          found <= (in == 1'b1) ? 1'b1 : 1'b0;
        end
      endcase
    end
  end

endmodule
