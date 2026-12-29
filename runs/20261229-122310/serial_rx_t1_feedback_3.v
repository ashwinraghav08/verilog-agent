module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state;

  parameter IDLE    = 2'b00;
  parameter BIT_3   = 2'b01;
  parameter BIT_2   = 2'b10;
  parameter BIT_1   = 2'b11;
  parameter DONE    = 2'b00; // Reuse IDLE encoding for state machine, logic handles done signal

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data <= 4'd0;
      done <= 1'b0;
      state <= IDLE;
    end else begin
      case (state)
        IDLE: begin
          if (start) begin
            data <= 4'd0;
            done <= 1'b0;
            state <= BIT_3;
          end else begin
            // Stay idle, keep current data and done values
            data <= data;
            done <= done;
            state <= IDLE;
          end
        end
        
        BIT_3: begin
          data[3] <= in;
          done    <= 1'b0;
          state   <= BIT_2;
        end
        
        BIT_2: begin
          data[2] <= in;
          done    <= 1'b0;
          state   <= BIT_1;
        end
        
        BIT_1: begin
          data[1] <= in;
          done    <= 1'b0;
          state   <= DONE; // Transition to a state that will set done high next cycle
        end
        
        DONE: begin
          data[0] <= in;
          done    <= 1'b1; // Set done high for this cycle
          state   <= IDLE; // Reset state to idle for next cycle
        end
        
        default: begin
          data <= 4'd0;
          done <= 1'b0;
          state <= IDLE;
        end
      endcase
    end
  end

endmodule
