module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state; // 0: Idle, 1: Bit0 (MSB), 2: Bit1, 3: Bit2, 4: Bit3 (LSB)/Done

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 2'b00;
      data  <= 4'b0000;
      done  <= 0;
    end
    else begin
      case (state)
        2'b00: // Idle
          if (start)
            state <= 2'b01; // Start receiving MSB
          else
            state <= 2'b00;

        2'b01: // Receive MSB (Bit 3)
          data[3] <= in;
          state <= 2'b10;

        2'b10: // Receive Bit 2
          data[2] <= in;
          state <= 2'b11;

        2'b11: // Receive Bit 1
          data[1] <= in;
          state <= 2'b00; // Move to LSB capture next cycle, but we need to capture LSB here? 
                            // Let's re-evaluate the edge count.
                            // Requirement: "next 4 rising edges each sample one bit".
                            // Sequence:
                            // Edge N (Start active): Sample Bit3 (MSB). State -> 1.
                            // Edge N+1: Sample Bit2. State -> 2.
                            // Edge N+2: Sample Bit1. State -> 3.
                            // Edge N+3: Sample Bit0 (LSB). State -> 4 (Done).
                            // After Edge N+3, done=1 for one cycle.
          state <= 2'b00; 
          // Wait, if I go to 2'b00 here, I miss the LSB capture on the 4th edge.
          // Let's fix the state logic to strictly follow "4 edges".
      endcase
    end
  end

  // Re-implementing with a clean counter/state machine to ensure exactly 4 samples
  reg [2:0] sm; // 0: Idle, 1: Bit3, 2: Bit2, 3: Bit1, 4: Bit0 (Done)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      sm <= 2'b00;
      data <= 4'b0000;
      done <= 0;
    end
    else begin
      case (sm)
        3'd0: // Idle State
          if (start)
            sm <= 3'd1; // Transition to receive MSB on next edge
          else
            sm <= 3'd0;

        3'd1: // Receive MSB (Bit 3)
          data[3] <= in;
          sm <= 3'd2;

        3'd2: // Receive Bit 2
          data[2] <= in;
          sm <= 3'd3;

        3'd3: // Receive Bit 1
          data[1] <= in;
          sm <= 3'd4;

        3'd4: // Receive LSB (Bit 0) - This is the 4th sample
          data[0] <= in;
          done   <= 1;
          sm     <= 3'd0; // Return to idle immediately after sampling LSB

        default:
          sm <= 3'd0;
      endcase
    end
  end

endmodule
