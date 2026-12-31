module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  // State encoding
  // IDLE: Waiting for start signal (count = 0)
  // SHIFTING: Receiving bits (count = 1 to 4)
  // DONE: Output pulse high (count = 5)
  
  reg [2:0] state;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 3'd0; // IDLE
      data  <= 4'd0;
      done  <= 1'b0;
    end else begin
      case (state)
        3'd0: begin // IDLE
          if (start) 
            state <= 3'd1; // Move to SHIFTING
          else 
            state <= 3'd0;
        end

        3'd1: begin // Shift bit 0 (MSB)
          data[3] <= in;
          state   <= 3'd2;
        end
        
        3'd2: begin // Shift bit 1
          data[2] <= in;
          state   <= 3'd3;
        end
        
        3'd3: begin // Shift bit 2
          data[1] <= in;
          state   <= 3'd4;
        end
        
        3'd4: begin // Shift bit 3 (LSB)
          data[0] <= in;
          state   <= 3'd5; // Move to DONE state
        end

        3'd5: begin // DONE state (pulse one cycle)
          done    <= 1'b0;
          state   <= 3'd0; // Return to IDLE
        end
      endcase
    end
  end

endmodule
