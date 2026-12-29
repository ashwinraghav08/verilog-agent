module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state;

  // State encoding: 0 = IDLE, 1 = BIT0, 2 = BIT1, 3 = BIT2, 4 = BIT3
  parameter IDLE = 2'b00;
  parameter BIT0 = 2'b01;
  parameter BIT1 = 2'b10;
  parameter BIT2 = 2'b11;
  parameter BIT3 = 2'b00; // Reused for logic, but we track count or state carefully

  // Let's use a counter approach for simplicity and clarity within the FSM
  reg [2:0] stage; // 0:IDLE, 1:BIT0, 2:BIT1, 3:BIT2, 4:BIT3
  
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      stage <= 3'd0;
      data  <= 4'b0;
      done  <= 0;
    end else begin
      case (stage)
        3'd0: // IDLE
          if (start) begin
            stage <= 3'd1; // Start receiving bit 0 (MSB)
          end
        
        3'd1: // Sample MSB
          data[3] <= in;
          stage   <= 3'd2;
          
        3'd2: // Sample next bit
          data[2] <= in;
          stage   <= 3'd3;

        3'd3: // Sample next bit
          data[1] <= in;
          stage   <= 3'd4;

        3'd4: // Sample LSB and finish
          data[0] <= in;
          stage   <= 3'd0;
          done    <= 1;
      endcase
    end
  end

  // Output logic for 'done'
  assign done = (stage == 3'd5) ? 1'b1 : 1'b0; 
  // Wait, the requirement says: "goes to 1 right after that edge". 
  // In the FSM above, stage transitions happen on the same clock edge as sampling.
  // So when we are in state 4 (just finished sampling LSB), we need done to be 1 for ONE cycle.
  // The current logic sets done=1 only if stage==5 which doesn't exist.
  
  // Let's refine the FSM to handle the 'done' pulse correctly.
  // State 0: IDLE
  // State 1: Sampling MSB
  // State 2: Sampling Bit 1
  // State 3: Sampling Bit 2
  // State 4: Sampling LSB -> After this edge, done becomes 1. Next edge goes to IDLE and done returns 0.

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      stage <= 3'd0;
      data  <= 4'b0;
      done  <= 0;
    end else begin
      case (stage)
        3'd0: // IDLE
          if (start) begin
            stage <= 3'd1; 
          end
        
        3'd1: // Sample MSB
          data[3] <= in;
          stage   <= 3'd2;
          
        3'd2: // Sample Bit 1
          data[2] <= in;
          stage   <= 3'd3;

        3'd3: // Sample Bit 2
          data[1] <= in;
          stage   <= 3'd4;

        3'd4: // Sample LSB
          data[0] <= in;
          stage   <= 3'd5; // Transition to a temporary "Done" state
      endcase
    end
  end
  
  // Assign done based on being in the temporary Done state
  assign done = (stage == 3'd5) ? 1'b1 : 1'b0;

endmodule
