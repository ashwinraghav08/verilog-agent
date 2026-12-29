module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [3:0] shift_reg;
  reg [1:0] state; // 0: Idle, 1: Sampling, 2: Done

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state     <= 2'b00;
      data      <= 4'd0;
      shift_reg <= 4'd0;
      done      <= 1'b0;
    end else begin
      case (state)
        2'b00: // Idle
          if (start) begin
            state     <= 2'b01;
            data      <= 4'd0;
            shift_reg <= 4'd0;
          end

        2'b01: // Sampling first bit
          if (in)
            shift_reg[3] <= 1'b1;
          else
            shift_reg[3] <= 1'b0;
          state     <= 2'b10;

        2'b10: // Sampling second bit
          if (in)
            shift_reg[2] <= 1'b1;
          else
            shift_reg[2] <= 1'b0;
          state     <= 2'b11;

        2'b11: // Sampling third bit
          if (in)
            shift_reg[1] <= 1'b1;
          else
            shift_reg[1] <= 1'b0;
          state     <= 2'b11; // Stay in sampling state for the last bit capture logic? 
                               // Wait, re-reading requirement: "next 4 rising edges each sample one bit".
                               // Let's correct state machine to count exactly 4 bits.
      endcase
    end
  end

  // Corrected State Machine Implementation
  reg [1:0] fsm_state;
  parameter IDLE = 2'b00;
  parameter BIT0 = 2'b01; // Capture MSB
  parameter BIT1 = 2'b10; // Capture 3rd bit (MSB-1)
  parameter BIT2 = 2'b11; // Capture 4th bit (LSB+1? No, just 3rd of 4)
  parameter DONE = 2'b00; // Actually we need 4 states for 4 bits + idle? 
                          // Let's simplify: Idle, Bit0, Bit1, Bit2, Done. That's 5 states.

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      fsm_state <= IDLE;
      data      <= 4'd0;
      done      <= 1'b0;
    end else begin
      case (fsm_state)
        IDLE: 
          if (start) begin
            fsm_state <= BIT0;
            data      <= 4'd0; // Ensure reset value before shifting
          end
        
        BIT0: 
          data[3] <= in;
          fsm_state <= BIT1;

        BIT1: 
          data[2] <= in;
          fsm_state <= BIT2;

        BIT2: 
          data[1] <= in;
          fsm_state <= BIT3; // Need a 4th state to hold the last bit? 
                             // Requirement: "next 4 rising edges each sample one bit".
                             // Edge 1: samples MSB -> data[3]
                             // Edge 2: samples next -> data[2]
                             // Edge 3: samples next -> data[1]
                             // Edge 4: samples LSB -> data[0]
          // So we need states for 4 captures.
          
        BIT3: 
          data[0] <= in;
          fsm_state <= DONE_STATE;

        DONE_STATE:
          done <= 1'b1;
          if (start) begin
             // If start is asserted again immediately, we might stay or reset?
             // Requirement: "stays 1 for exactly one clock cycle, then returns to 0 and the module is idle again".
             // This implies on the *next* clock edge after done=1, it goes to idle.
             // However, if start is high during this cycle, does it trigger a new message?
             // "While idle, if start is 1 on a rising edge... a message begins."
             // If we are in DONE_STATE (which is effectively an active state waiting to go idle), 
             // and start is high, should we reset to IDLE immediately or wait for next cycle?
             // Usually, "returns to 0" implies the transition happens.
             // Let's assume if start is high while in DONE_STATE, it transitions to IDLE and starts new sequence?
             // Or strictly: done=1 for one cycle, then idle. If start comes during that one cycle, does it restart?
             // Re-reading: "stays 1 for exactly one clock cycle, then returns to 0".
             // This suggests the duration of done=1 is fixed (1 cycle). 
             // If start arrives in that cycle, the behavior isn't explicitly defined as "ignore" or "restart".
             // But standard UART logic: Start bit detection resets state.
             // Let's implement: In DONE_STATE, if start is 1, go to IDLE immediately? 
             // No, "returns to 0" implies a timing constraint on the done signal itself.
             // Interpretation: The state machine forces done=1 for one cycle regardless of input, then goes idle.
             // If start comes during that cycle, it might be ignored or trigger a new sequence depending on implementation.
             // Safest interpretation for "returns to 0": On the clock edge *after* the cycle where done=1, go to IDLE.
             // If start is high then, we are in IDLE state at posedge clk, so we can catch it.
             fsm_state <= IDLE;
          end
        
        default:
          fsm_state <= IDLE;
      endcase
    end
  end

endmodule
