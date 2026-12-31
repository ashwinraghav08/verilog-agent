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

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      data  <= 4'd0;
      done  <= 1'b0;
    end else begin
      case (state)
        IDLE: begin
          if (start)
            state <= BIT_0;
          else
            state <= IDLE;
        end

        BIT_0: begin
          data[3] <= in;
          state   <= BIT_1;
        end

        BIT_1: begin
          data[2] <= in;
          state   <= BIT_2;
        end

        BIT_2: begin
          data[1] <= in;
          state   <= BIT_3;
        end

        BIT_3: begin
          data[0] <= in;
          state   <= IDLE;
          done    <= 1'b1; // Set done for this cycle
        end
      
        default: begin
          state <= IDLE;
          data  <= 4'd0;
          done  <= 1'b0;
        end
      endcase
    end
  end

  // Logic to set the 'done' output based on state machine transitions.
  // The requirement states done is 1 for exactly one clock cycle after the 4th bit is sampled.
  // In the FSM above, 'done' is set inside BIT_3 state at the rising edge.
  // To ensure it goes back to 0 in the next cycle (while staying in IDLE or moving through states),
  // we need an explicit assignment for 'done' outside the synchronous block 
  // or manage it carefully within the logic flow.
  
  // Since 'done' is a wire, we must assign it combinatorially based on the state.
  // We want done=1 only when we just finished sampling the last bit.
  // In our FSM, state BIT_3 represents the moment after the last bit is captured but before resetting to IDLE logic completes fully? 
  // Actually, looking at the FSM: 
  // When in BIT_3, we capture data[0] and transition to IDLE. 
  // The requirement says "goes to 1 right after that edge". 
  // If we set done=1 inside the clocked block for state BIT_3, it is latched for the whole cycle.
  // Then in the next cycle (IDLE state), done must be 0.
  
  assign done = (state == BIT_3);

endmodule
