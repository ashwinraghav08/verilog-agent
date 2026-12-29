module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state;
  
  // State encoding: 0 = idle, 1 = sampling bit 3 (MSB), 
  //                  2 = sampling bit 2, 3 = sampling bit 1, 
  //                  4 = sampling bit 0 (LSB)
  parameter IDLE    = 2'b00;
  parameter BIT_3   = 2'b01;
  parameter BIT_2   = 2'b10;
  parameter BIT_1   = 2'b11;
  parameter BIT_0   = 2'b00; // Reusing IDLE encoding logic but tracking count

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      data  <= 4'd0;
      done  <= 1'b0;
    end else begin
      case (state)
        IDLE: begin
          if (start) begin
            state <= BIT_3;
            data  <= 4'd0; // Reset data before starting capture
            done  <= 1'b0;
          end
        end
        
        BIT_3: begin
          data[3] <= in;
          state   <= BIT_2;
          done    <= 1'b0;
        end
        
        BIT_2: begin
          data[2] <= in;
          state   <= BIT_1;
          done    <= 1'b0;
        end
        
        BIT_1: begin
          data[1] <= in;
          state   <= BIT_0;
          done    <= 1'b0;
        end
        
        BIT_0: begin
          data[0] <= in;
          state   <= IDLE;
          done    <= 1'b1; // Set done high for this cycle
        end
        
        default: begin
          state <= IDLE;
          done  <= 1'b0;
        end
      endcase
    end
  end

endmodule
