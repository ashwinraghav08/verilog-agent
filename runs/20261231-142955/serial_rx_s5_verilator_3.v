module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg        [3:0] data,
  output reg        done
);

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data   <= 4'd0;
      done   <= 1'b0;
      state  <= 2'd0;
    end
    else begin
      case (state)
        2'd0: begin // Idle
          if (start)
            state <= 2'd1;
          else
            state <= 2'd0;
        end

        2'd1: begin // Collect MSB (Bit 3)
          data[3] <= in;
          state   <= 2'd2;
        end

        2'd2: begin // Collect Bit 2
          data[2] <= in;
          state   <= 2'd3;
        end

        2'd3: begin // Collect Bit 1
          data[1] <= in;
          state   <= 2'd4;
        end

        2'd4: begin // Collect LSB (Bit 0)
          data[0] <= in;
          done    <= 1'b1; // Set done high immediately after sampling last bit
          state   <= 2'd5; // Transition to hold state
        end
        
        2'd5: begin // Hold state (done is already set, wait one cycle)
          state   <= 2'd0; // Reset state for next message
          done    <= 1'b0; // Clear done after the required one clock cycle
        end

        default: begin
          state   <= 2'd0;
          data    <= 4'd0;
          done    <= 1'b0;
        end
      endcase
    end
  end

endmodule
