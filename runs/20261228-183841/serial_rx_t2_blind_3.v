module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state;
  
  // State encoding: 0 = idle, 1 = bit0, 2 = bit1, 3 = bit2, 4 = bit3 (done)
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 3'd0;
      data  <= 4'd0;
      done  <= 1'b0;
    end else begin
      case (state)
        3'd0: begin // Idle state
          if (start) begin
            state <= 3'd1;
            data  <= 4'd0;
            done  <= 1'b0;
          end
        end
        3'd1: begin // Sample MSB
          state <= 3'd2;
          data  <= {in, data[3:1]};
          done  <= 1'b0;
        end
        3'd2: begin // Sample bit 2
          state <= 3'd3;
          data  <= {in, data[3:2]};
          done  <= 1'b0;
        end
        3'd3: begin // Sample bit 3
          state <= 3'd4;
          data  <= {in, data[3:3]};
          done  <= 1'b0;
        end
        3'd4: begin // Done state (last bit just sampled)
          state <= 3'd0;
          data  <= data; // Hold value
          done  <= 1'b1; // Assert done for one cycle
        end
      endcase
    end
  end

endmodule
