module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state;

  parameter IDLE    = 2'b00;
  parameter BIT_3   = 2'b01;
  parameter BIT_2   = 2'b10;
  parameter BIT_1   = 2'b11;
  parameter DONE    = 2'b00; // Reuse IDLE state for logic, handled by counter

  reg [1:0] count;
  
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data <= 4'd0;
      done <= 1'b0;
      // State implicitly handled by count logic below, no need for explicit state reg if we use a counter approach
      // However, to strictly follow state machine style without wire errors:
      count <= 2'b00;
    end else begin
      case (count)
        2'b00: begin // Idle
          if (start) begin
            data <= 4'd0;
            done <= 1'b0;
            count <= 2'b01; // Start capturing MSB
          end else begin
            // Stay idle, data and done unchanged
            count <= 2'b00;
          end
        end
        
        2'b01: begin // Capture MSB (bit 3)
          data[3] <= in;
          done    <= 1'b0;
          count   <= 2'b10;
        end
        
        2'b10: begin // Capture bit 2
          data[2] <= in;
          done    <= 1'b0;
          count   <= 2'b11;
        end
        
        2'b11: begin // Capture bit 1
          data[1] <= in;
          done    <= 1'b0;
          count   <= 2'b00; // Next cycle will be DONE state
        end
        
        2'b00: begin // This case is effectively the "DONE" state entry from previous step? 
                     // Wait, logic flow: 
                     // State 00 (Idle) -> on start -> State 01 (Bit3)
                     // State 01 -> State 10 (Bit2)
                     // State 10 -> State 11 (Bit1)
                     // State 11 -> State 00 (Done/Idle transition)
          
          if (count == 2'b11) begin
            data[0] <= in;
            done    <= 1'b1; // Set done high for THIS cycle
            count   <= 2'b00; // Reset to idle for next cycle
          end else begin
             // Should not reach here if logic is correct, but safety fallback
             count <= 2'b00;
          end
        end
        
        default: begin
          data <= 4'd0;
          done <= 1'b0;
          count <= 2'b00;
        end
      endcase
    end
  end

endmodule
