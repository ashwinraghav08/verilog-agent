module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state;

  // State encoding: 0 = idle, 1 = bit 0 ready, 2 = bit 1 ready, 3 = bit 2 ready, 4 = bit 3 ready (done)
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= 2'b00;
    else begin
      case (state)
        2'b00: begin
          if (start)
            state <= 2'b01;
          else
            state <= 2'b00;
        end
        2'b01: begin
          data[3] <= in;
          state   <= 2'b10;
        end
        2'b10: begin
          data[2] <= in;
          state   <= 2'b11;
        end
        2'b11: begin
          data[1] <= in;
          state   <= 2'b00; // Wait for next start before shifting? 
                              // Actually, we need to shift out the first bit after collecting 4.
                              // Let's re-evaluate state machine logic based on requirement:
                              // "next 4 rising edges each sample one bit... most significant bit first"
          // Revised State Machine Logic below to ensure correct timing and data holding.
        end
      endcase
    end
  end

  // Corrected State Machine with proper bit shifting and state transitions
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 2'b00;
      data  <= 4'b0000;
      done  <= 0;
    end
    else begin
      case (state)
        2'b00: begin // Idle
          if (start)
            state <= 2'b01; // Start receiving bit MSB
          else
            state <= 2'b00;
        end
        2'b01: begin // Received MSB, waiting for next bit
          data[3] <= in;
          if (in !== 'bx) 
            state <= 2'b01; // Stay in state 01 if we have received a valid bit? 
                              // No, the requirement says "next 4 rising edges each sample one bit".
                              // This implies a fixed sequence regardless of data value.
          // Let's use a counter approach for clarity and robustness against 'x' or specific timing logic issues.
        end
      endcase
    end
  end

  // Redesigning with a counter/state machine for precise "4 edges" sampling
  reg [1:0] cnt;
  
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      cnt <= 2'b00;
      data <= 4'b0000;
      done <= 0;
    end
    else begin
      if (cnt == 2'b11 && start) begin // If we are at state 3 (counted 0,1,2) and start is asserted
         cnt <= 2'b00;
         data[3] <= in; // Capture MSB
      end
      else if (cnt >= 2'b00 && cnt < 2'b11) begin
        cnt <= cnt + 1'b1;
        case (cnt)
          2'b01: data[2] <= in;
          2'b10: data[1] <= in;
          2'b11: data[0] <= in;
        endcase
      end
      else begin
        // Reset logic handled by start condition above
      end
    end
  end

  // Let's rewrite the state machine cleanly to match the "4 rising edges" requirement exactly.
  // States: IDLE, BIT0, BIT1, BIT2, DONE
  
  reg [2:0] sm; // 0=IDLE, 1=BIT0, 2=BIT1, 3=BIT2, 4=DONE

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      sm <= 2'b00;
    else begin
      case (sm)
        3'd0: // IDLE
          if (start)
            sm <= 3'd1; // Move to receive MSB
          else
            sm <= 3'd0;
            
        3'd1: // Receive MSB
          data[3] <= in;
          sm <= 3'd2; // Move to next bit position

        3'd2: // Receive Bit 1
          data[2] <= in;
          sm <= 3'd3;

        3'd3: // Receive Bit 2
          data[1] <= in;
          sm <= 3'd4;

        3'd4: // Receive LSB (Bit 3)
          data[0] <= in;
          done <= 1;
          sm <= 3'd0; // Return to idle after this cycle

        default:
          sm <= 3'd0;
      endcase
    end
  end

endmodule
