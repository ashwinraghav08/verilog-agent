module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [3:0] count;
  reg       state; // 0: Idle, 1: Receiving

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state     <= 1'b0;
      count     <= 4'd0;
      data      <= 4'd0;
      done      <= 1'b0;
    end else begin
      case (state)
        1'b0: begin // Idle State
          if (start) begin
            state   <= 1'b1;
            count   <= 4'd0;
            data    <= 4'd0;
            done    <= 1'b0;
          end
        end
        1'b1: begin // Receiving State
          if (count < 4'd3) begin
            // Sample MSB first, so shift left and insert new bit at LSB
            data    <= {data[3:1], in};
            count   <= count + 1;
          end else begin
            // Last bit sampled. Set done to 1 for exactly one cycle.
            done    <= 1'b1;
            state   <= 1'b0; // Return to idle immediately after setting done
          end
        end
      endcase
    end
  end

endmodule
