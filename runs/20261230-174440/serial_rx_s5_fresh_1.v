module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state;
  localparam IDLE = 2'b00;
  localparam SHIFTING = 2'b01;
  localparam DONE = 2'b10;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      data <= 4'd0;
      done <= 1'b0;
    end else begin
      case (state)
        IDLE: begin
          if (start) begin
            state <= SHIFTING;
          end
        end
        
        SHIFTING: begin
          data <= {in, data[3:1]}; // Shift in new bit at MSB
          if (done_flag_check) begin
             // Logic to determine when to transition to DONE state needs a flag or counter approach
             // Since we need 'done' to pulse for exactly one cycle after the 4th bit,
             // we can use a separate logic path or a finite state machine with explicit states.
             // Let's refine the FSM to be clearer: IDLE -> SHIFTING (x1) -> DONE (pulse) -> IDLE.
          end
        end
        
        DONE: begin
          state <= IDLE;
          done <= 1'b1; // Pulse high for this cycle
        end
      
        default: state <= IDLE;
      endcase
    end
  end

endmodule
