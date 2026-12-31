module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [3:0] state; // 0: Idle, 1-4: Sampling bits, 5: Done pulse

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 0;
      data  <= 4'b0;
      done  <= 0;
    end
    else begin
      case (state)
        0: // Idle
          if (start) begin
            state <= 1;
            data  <= 4'b0;
            done  <= 0;
          end
          else begin
            state <= 0;
            done  <= 0;
          end

        1: // Sample MSB (Bit 3)
          data  <= {in, 3'b0};
          state <= 2;
          done  <= 0;

        2: // Sample Bit 2
          data  <= {data[2], in, 2'b0};
          state <= 3;
          done  <= 0;

        3: // Sample Bit 1
          data  <= {data[2:1], in, 1'b0};
          state <= 4;
          done  <= 0;

        4: // Sample LSB (Bit 0) & Set Done
          data  <= {data[2:0], in};
          state <= 5;
          done  <= 1;

        5: // Pulse Done for one cycle, then return to Idle
          state <= 0;
          done  <= 0;

        default:
          state <= 0;
          done  <= 0;
      endcase
    end
  end

endmodule
