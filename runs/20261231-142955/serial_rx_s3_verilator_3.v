module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg        [3:0] data,
  output wire       done
);

  reg [2:0] state;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 3'd0;
      data  <= 4'd0;
      // 'done' is declared as a wire, so we cannot assign it here.
      // We will handle 'done' in a separate continuous assignment or via the state logic output.
    end else begin
      case (state)
        3'd0: begin // IDLE
          if (start) begin
            state <= 3'd1;
            data  <= 4'd0;
          end else begin
            data <= data;
          end
        end
        
        3'd1: begin // Sample MSB
          data[3] <= in;
          state   <= 3'd2;
          data    <= data;
        end
        
        3'd2: begin // Sample Bit 2
          data[2] <= in;
          state   <= 3'd3;
          data    <= data;
        end
        
        3'd3: begin // Sample LSB (4th bit)
          data[1] <= in;
          state   <= 3'd4;
          data    <= data;
        end
        
        3'd4: begin // Done Active (Hold state for one cycle)
          state <= 3'd0;
          data  <= data;
        end
        
        default: begin
          state  <= 3'd0;
          data   <= 4'd0;
        end
      endcase
    end
  end

  // Continuous assignment to drive the wire 'done' based on state
  assign done = (state == 3'd4) ? 1'b1 : 1'b0;

endmodule
