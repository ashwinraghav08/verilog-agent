module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  // State register for FSM
  reg [1:0] state;

  // Parameter definitions for states
  parameter IDLE = 2'b00;
  parameter BIT_0 = 2'b01; // Sample MSB
  parameter BIT_1 = 2'b10;
  parameter BIT_2 = 2'b11; // Sample LSB
  parameter BIT_3 = 2'b11; // Wait, let's re-map to avoid collision with BIT_2 if using 2 bits. 
                             // Actually, standard counting: 00, 01, 10, 11.
                             // Let's redefine clearly:
                             // IDLE: 00
                             // BIT_0 (MSB): 01
                             // BIT_1: 10
                             // BIT_2 (LSB): 11 -> This is the 4th bit.

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      data  <= 4'd0;
      done  <= 1'b0;
    end else begin
      case (state)
        IDLE: begin
          if (start)
            state <= BIT_0; // Move to sample MSB
          else
            state <= IDLE;
        end

        BIT_0: begin
          data[3] <= in;   // Sample MSB
          state   <= BIT_1;
        end

        BIT_1: begin
          data[2] <= in;   // Sample next bit
          state   <= BIT_2;
        end

        BIT_2: begin
          data[1] <= in;   // Sample next bit
          state   <= IDLE; // Transition to idle immediately after sampling LSB? 
                            // No, we need to hold the state for one cycle to output done=1.
                            // If we jump to IDLE immediately, done will be 0 unless we handle it differently.
                            // Strategy: Use a temporary state or logic.
                            // Let's use a specific "Ready" state or just rely on the previous state.
          // Revised Strategy: 
          // State machine: IDLE -> B0 -> B1 -> B2 -> READY -> IDLE?
          // Or simply: IDLE, B0, B1, B2. In B2 we sample LSB. Next cycle should be done=1 and reset.
          // To get done=1 for exactly one cycle, we can stay in a state where data is full but not yet idle, 
          // OR use combinational logic for 'done' based on the *next* state or current state history.
          
          // Simplest robust FSM approach:
          // State 0: IDLE (00)
          // State 1: B0 (01) - Sampling MSB
          // State 2: B1 (10) - Sampling bit 2
          // State 3: B2 (11) - Sampling LSB. At the end of this cycle, data is full.
          // We need a state 4 (100) or similar to represent "Data Ready / Done=1".
          // Let's expand state encoding to 3 bits to be safe, or use logic for done.
          
          // Let's redefine parameters with unique values and add a 'DONE' state.
        end
      
      endcase
    end
  end

endmodule
