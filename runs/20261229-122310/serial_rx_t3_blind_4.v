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
  // 2'b00: Idle
  // 2'b01: Received 1st bit (MSB)
  // 2'b10: Received 2nd bit
  // 2'b11: Received 3rd bit
  
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 2'b00;
      data  <= 4'd0;
      done  <= 1'b0;
    end else begin
      case (state)
        2'b00: begin // Idle
          if (start) begin
            state <= 2'b01;
            data  <= 4'd0; // Reset data on start edge before shifting
            done  <= 1'b0;
          end
        end
        
        2'b01: begin // Received MSB
          if (!done) begin
            state <= 2'b10;
            data  <= {in, data[3:1]}; // Shift in new bit at MSB
          end
        end
        
        2'b10: begin // Received 2nd bit
          if (!done) begin
            state <= 2'b11;
            data  <= {in, data[3:2]};
          end
        end
        
        2'b11: begin // Received 3rd bit (need one more to make 4 bits)
          if (!done) begin
            state <= 2'b00; // Return to idle after receiving 4th bit logic handled below
            data  <= {in, data[3:1]};
            done  <= 1'b1;   // Set done high for exactly one cycle
          end
        end
        
        default: begin
          state <= 2'b00;
          data  <= 4'd0;
          done  <= 1'b0;
        end
      endcase
    end
  end

endmodule
