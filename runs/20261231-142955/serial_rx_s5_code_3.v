module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg        [3:0] data,
  output wire       done
);

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data   <= 4'b0;
      done   <= 1'b0;
      state  <= IDLE;
    end
    else begin
      case (state)
        IDLE:
          if (start)
            state <= SHIFTING;
          else
            state <= IDLE;

        SHIFTING:
          data[3] <= in; // Sample MSB first
          if (count == 0)
            count <= 1'b1;
          else if (count == 1) begin
            data[2] <= in;
            count <= 2'b2;
          end
          else if (count == 2) begin
            data[1] <= in;
            count <= 3'b3;
          end
          else begin // count == 3
            data[0] <= in;
            count <= 4'b4;
            state  <= DONE;
          end

        DONE:
          done    <= 1'b1;
          count   <= 4'b0;
          data    <= data; // Hold value, prevent re-sampling if clock glitches or in changes
          state   <= IDLE;
      endcase
    end
  end

endmodule
