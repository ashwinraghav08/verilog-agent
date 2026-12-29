module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state;

  // State encoding
  // 2: Idle
  // 3: Sampling bit 0 (MSB)
  // 4: Sampling bit 1
  // 5: Sampling bit 2
  // 6: Sampling bit 3 (LSB)
  localparam IDLE = 2'b00;
  localparam STATE_0 = 2'b01;
  localparam STATE_1 = 2'b10;
  localparam STATE_2 = 2'b11;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= IDLE;
    else
      case (state)
        IDLE: if (start)
                 state <= STATE_0;
        STATE_0: state <= STATE_1;
        STATE_1: state <= STATE_2;
        STATE_2: state <= 2'b00; // Transition to a temporary state or handle logic below
      endcase
  end

  // Note: The above FSM logic needs adjustment to match the specific "4th edge samples LSB, then done goes high" requirement.
  // Let's rewrite with a cleaner state machine that tracks the bit count and handles the 'done' pulse correctly.
  
  reg [2:0] sm;
  reg [3:0] temp_data;

  localparam S_IDLE = 3'b000;
  localparam S_SAMPLE_0 = 3'b001; // Sample MSB
  localparam S_SAMPLE_1 = 3'b010; // Sample bit 2
  localparam S_SAMPLE_2 = 3'b011; // Sample bit 3
  localparam S_SAMPLE_3 = 3'b100; // Sample LSB, then set done and shift to finish state

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      sm <= S_IDLE;
      temp_data <= 4'd0;
    end else begin
      case (sm)
        S_IDLE: 
          if (start)
            sm <= S_SAMPLE_0;
        
        S_SAMPLE_0: begin
          temp_data[3] <= in;
          sm <= S_SAMPLE_1;
        end
        
        S_SAMPLE_1: begin
          temp_data[2] <= in;
          sm <= S_SAMPLE_2;
        end
        
        S_SAMPLE_2: begin
          temp_data[1] <= in;
          sm <= S_SAMPLE_3;
        end
        
        S_SAMPLE_3: begin
          temp_data[0] <= in;
          // After sampling the 4th bit, we move to a state that sets done=1 for one cycle
          sm <= 3'b101; 
        end
        
        3'b101: 
          // This state represents "just finished sampling, output valid for 1 cycle"
          // We need to transition back to S_IDLE at the next clock edge after this pulse.
          // However, the requirement says "stays 1 for exactly one clock cycle".
          // If we are in state 101 at time T, done is 1. At time T+1 (next posedge), we must go to S_IDLE.
          sm <= S_IDLE;
      endcase
    end
  end

  assign data = temp_data;

  // Logic for 'done': It should be 1 only when in the state where the 4th bit was just sampled.
  // In our FSM, that is state S_SAMPLE_3 at the moment of sampling, but we transition out immediately?
  // Let's refine: 
  // Clock Edge T0: Start detected -> Enter S_SAMPLE_0
  // Clock Edge T1: Sample MSB -> Enter S_SAMPLE_1
  // Clock Edge T2: Sample Bit2 -> Enter S_SAMPLE_2
  // Clock Edge T3: Sample LSB -> Enter "Done" state (let's call it S_DONE)
  // In S_DONE, done=1. Next clock edge, go to S_IDLE, done=0.

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      sm <= S_IDLE;
      data <= 4'd0;
    end else begin
      case (sm)
        S_IDLE: 
          if (start)
            sm <= S_SAMPLE_0;
        
        S_SAMPLE_0: begin
          data[3] <= in;
          sm <= S_SAMPLE_1;
        end
        
        S_SAMPLE_1: begin
          data[2] <= in;
          sm <= S_SAMPLE_2;
        end
        
        S_SAMPLE_2: begin
          data[1] <= in;
          sm <= S_SAMPLE_3;
        end
        
        S_SAMPLE_3: begin
          data[0] <= in;
          sm <= S_DONE;
        end
        
        S_DONE: 
          sm <= S_IDLE;
      endcase
    end
  end

  assign done = (sm == S_DONE) ? 1'b1 : 1'b0;

endmodule
