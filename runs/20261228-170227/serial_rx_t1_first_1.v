module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state;
  parameter IDLE = 2'b00;
  parameter RECV = 2'b01;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data   <= 4'b0;
      done   <= 0;
      state  <= IDLE;
    end else begin
      case (state)
        IDLE: begin
          if (start) begin
            state  <= RECV;
            data   <= 4'b0;
          end
        end
        RECV: begin
          // Sample bit into the next available position from MSB
          if (done) begin
            // This block executes after the 4th bit is sampled
            done   <= 1;
            state  <= IDLE;
          end else begin
            // Shift left and insert new bit at LSB
            data   <= {data[3:1], in};
            if (!done) begin
              // Check if we have received 4 bits (state counter approach or edge detection)
              // Since we need 'done' to go high exactly after the 4th edge,
              // we can count edges internally.
              state <= RECV; // Stay in recv state until done flag logic handles transition
            end
          end
        end
      endcase
    end
  end

  // Logic to generate 'done' signal based on internal counting of received bits
  // Since the requirement says "done is 0 until the 4th bit is sampled, goes to 1 right after that edge",
  // we need a separate counter or state machine logic to track how many bits have been received.
  
  reg [2:0] count;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data   <= 4'b0;
      done   <= 0;
      count  <= 0;
    end else begin
      case (state)
        IDLE: begin
          if (start) begin
            state  <= RECV;
            data   <= 4'b0;
            count  <= 0;
          end
        end
        RECV: begin
          // On every clock edge in this state, we sample a bit
          data   <= {data[3:1], in};
          if (count < 3) begin
            count <= count + 1;
          end else begin
            // We have just sampled the 4th bit (count was 2, now becomes 3? No, let's re-evaluate logic)
            // Let's use a simpler state machine with explicit stages for clarity and correctness.
            // State 0: Idle
            // State 1: Received 1st bit (MSB)
            // State 2: Received 2nd bit
            // State 3: Received 3rd bit
            // State 4: Received 4th bit (LSB) -> Set done, then go back to Idle next cycle
          end
        end
      endcase
    end
  end

  // Re-implementing with a cleaner state machine to strictly meet the timing requirements
  reg [2:0] sm_state;
  parameter S_IDLE = 3'b000;
  parameter S_1    = 3'b001; // MSB received
  parameter S_2    = 3'b010; // 2nd bit received
  parameter S_3    = 3'b011; // 3rd bit received
  parameter S_4    = 3'b100; // LSB received (done=1 active here)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data   <= 4'b0;
      done   <= 0;
      sm_state <= S_IDLE;
    end else begin
      case (sm_state)
        S_IDLE: begin
          if (start) begin
            sm_state <= S_1;
            data   <= 4'b0;
            done   <= 0;
          end
        end
        S_1: begin
          data   <= {data[3:1], in};
          sm_state <= S_2;
          done    <= 0;
        end
        S_2: begin
          data   <= {data[3:1], in};
          sm_state <= S_3;
          done    <= 0;
        end
        S_3: begin
          data   <= {data[3:1], in};
          sm_state <= S_4;
          done    <= 0; // Will be set to 1 in the next cycle logic or here? 
                        // Requirement: "goes to 1 right after that edge".
                        // If we are in S_4 at posedge clk, it means the 4th bit was just sampled.
                        // So 'done' should become 1 immediately in this cycle's output logic?
                        // But done is an output wire driven by a reg or combinational?
                        // Let's drive 'done' in the same always block as state update to ensure timing.
          done    <= 0; 
        end
        S_4: begin
          // This state is entered after sampling the 4th bit.
          // We need 'done' to be 1 for exactly one clock cycle.
          data   <= {data[3:1], in}; // Sample last bit (LSB)
          sm_state <= S_IDLE;       // Return to idle immediately after this edge?
                                     // Requirement: "stays 1 for exactly one clock cycle, then returns to 0 and the module is idle again."
                                     // This implies:
                                     // Edge N (4th bit): Sample data. Set done=1. Enter S_IDLE? No, if we enter S_IDLE immediately, 
                                     // the 'done' assignment in the next cycle will reset it.
          done    <= 1;             // Set done to 1 for this cycle
        end
      endcase
    end
  end

endmodule
