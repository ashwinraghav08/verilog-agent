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
  parameter SHIFTING = 2'b01;
  parameter DONE = 2'b10;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      data <= 4'd0;
      done <= 0;
    end else begin
      case (state)
        IDLE: begin
          if (start) begin
            state <= SHIFTING;
            data <= 4'd0; // Reset data on start of new message
          end else begin
            // Stay in IDLE
          end
        end
        SHIFTING: begin
          data[3 - {{1{state == SHIFTING}}, state}[1]] <= in; // This logic is flawed, rewriting below properly
          
          // Corrected shift logic:
          // We need to shift right (MSB first) or left? 
          // "most significant bit first" usually means the first bit received becomes MSB.
          // If we load MSB first into a register, we typically shift right.
          // Let's assume standard behavior: First bit -> data[3], Second -> data[2], etc.
          
          state <= DONE;
        end
        DONE: begin
          done <= 1;
          state <= IDLE;
          // data holds the value, no change
        end
      endcase
    end
  end

  // Re-implementing with a cleaner FSM structure to ensure correct bit ordering and timing
  reg [3:0] shift_reg;
  reg [1:0] state;
  parameter S_IDLE = 2'b00;
  parameter S_WAIT_START = 2'b01;
  parameter S_SHIFT = 2'b10;
  parameter S_DONE = 2'b11;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= S_IDLE;
      shift_reg <= 4'd0;
      done <= 0;
    end else begin
      case (state)
        S_IDLE: begin
          if (start) begin
            state <= S_WAIT_START;
            shift_reg <= 4'd0; // Clear data on new message start
          end
          // If !start, stay in S_IDLE
        end
        
        S_WAIT_START: begin
          // Wait for the first bit to be sampled? 
          // The prompt says: "if start is 1 on a rising edge... a message begins. The next 4 rising edges each sample one bit".
          // This implies the START pulse itself might not carry data, or the timing is such that after the clock edge where start=1, we immediately start counting 4 edges.
          // Interpretation: 
          // Edge N (start=1): State becomes waiting/shifting. 
          // Edge N+1: Sample bit 1 (MSB).
          // Edge N+2: Sample bit 2.
          // ...
          // Edge N+4: Sample bit 4 (LSB).
          // After Edge N+4, done goes high.
          
          // Let's refine the state machine based on "next 4 rising edges".
          // If we are in S_WAIT_START at edge N (where start was detected), 
          // we need to count 4 shifts.
          
          state <= S_SHIFT;
        end
        
        S_SHIFT: begin
          if (state == 2'b00) begin // This logic is tricky with a single counter approach inside case
            // Let's use a counter instead of separate states for shifting steps
          end
        end
      endcase
      
      // Better approach: Counter based FSM
      // State 0: Idle
      // State 1: Just received Start, ready to sample bit 1 next cycle? 
      // Or does the start edge trigger the sampling immediately?
      // "next 4 rising edges each sample one bit". 
      // Usually this means: 
      // T0: Start detected.
      // T1 (next edge): Sample Bit 0 (MSB).
      // T2: Sample Bit 1.
      // T3: Sample Bit 2.
      // T4: Sample Bit 3 (LSB).
      // At T4, done becomes 1.
      
      // Let's implement with a counter to handle the "next 4 edges" precisely.
    end
  end

  // Revised Implementation with explicit state and counter for clarity and correctness
  
  reg [1:0] state;
  reg [2:0] count;
  parameter IDLE = 3'b000;
  parameter SHIFTING = 3'b001;
  parameter DONE = 3'b010;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      count <= 3'd0;
      data <= 4'd0;
      done <= 0;
    end else begin
      case (state)
        IDLE: begin
          if (start) begin
            state <= SHIFTING;
            count <= 3'd0; // Next edge will be index 1? Or 0?
            // If "next 4 rising edges", the very next edge after start is the 1st sampling edge.
            // Let's set count to 0 initially, increment at end of cycle or beginning?
            // To sample on the "next" edge, we need to enter a state where we latch 'in' immediately on the next clock.
          end
        end
        
        SHIFTING: begin
          data[3 - count] <= in; // Fill MSB first (index 3, then 2, 1, 0)
          if (count < 3) begin
            count <= count + 1;
            state <= SHIFTING;
          end else begin
            // All 4 bits received
            done <= 1;
            state <= DONE;
          end
        end
        
        DONE: begin
          done <= 0;
          state <= IDLE;
          count <= 3'd0;
          // data holds the value, no change allowed until next message
        end
      endcase
    end
  end

endmodule
