module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 0;
      data  <= 4'b0;
      done  <= 0;
    end else begin
      case (state)
        0: begin // Idle
          if (start) begin
            state   <= 1;
            data    <= 4'b0;
            done    <= 0;
          end else begin
            state   <= 0;
            data    <= 4'b0;
            done    <= 0;
          end
        end

        1: begin // Sample MSB (Bit 3)
          data[3] <= in;
          state   <= 2;
          done    <= 0;
        end

        2: begin // Sample Bit 2
          data[2] <= in;
          state   <= 3;
          done    <= 0;
        end

        3: begin // Sample Bit 1
          data[1] <= in;
          state   <= 4;
          done    <= 0;
        end

        4: begin // Sample LSB (Bit 0)
          data[0] <= in;
          state   <= 0;
          done    <= 1; // Set to 1 for this cycle only
        end

        default: begin
          state  <= 0;
          data   <= 4'b0;
          done   <= 0;
        end
      endcase
    end
  end

endmodule
