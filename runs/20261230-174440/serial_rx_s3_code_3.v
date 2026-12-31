module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state; // 0: Idle, 1: Read MSB, 2: Read bit 2, 3: Read bit 1, 4: Read LSB & Pulse Done, 5: Hold Data

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state   <= 0;
      data    <= 4'b0;
      done    <= 0;
    end
    else begin
      case (state)
        0: // Idle
          if (start) begin
            state   <= 1;
            data    <= 4'b0;
            done    <= 0;
          end
          else begin
            state   <= 0;
            done    <= 0;
          end

        1: // Read MSB (Bit 3)
          data     <= {in, 3'b0};
          state    <= 2;
          done     <= 0;

        2: // Read Bit 2
          data     <= {data[3], in, 2'b0};
          state    <= 3;
          done     <= 0;

        3: // Read Bit 1
          data     <= {data[3:1], in, 1'b0};
          state    <= 4;
          done     <= 0;

        4: // Read LSB (Bit 0) and set done
          data     <= {data[3:2], in};
          state    <= 5;
          done     <= 1;

        5: // Hold Data, pulse done for one cycle, then return to idle
          state    <= 0;
          done     <= 0;
          // data is retained here as it is not assigned a new value

        default:
          state    <= 0;
          data     <= 4'b0;
          done     <= 0;
      endcase
    end
  end

endmodule
