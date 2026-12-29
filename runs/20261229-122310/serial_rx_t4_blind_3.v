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
  // 2'b00: IDLE
  // 2'b01: BIT_0 (MSB)
  // 2'b10: BIT_1
  // 2'b11: BIT_2, BIT_3 (LSB), then DONE

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 2'b00;
      data  <= 4'b0000;
      done  <= 1'b0;
    end else begin
      case (state)
        2'b00: begin
          if (start) begin
            state <= 2'b01;
            data  <= 4'b0000;
            done  <= 1'b0;
          end
        end
        2'b01: begin
          state <= 2'b10;
          data[3] <= in;
          done    <= 1'b0;
        end
        2'b10: begin
          state <= 2'b11;
          data[2] <= in;
          done    <= 1'b0;
        end
        2'b11: begin
          state <= 2'b00;
          data[1] <= in;
          data[0] <= in;
          done    <= 1'b1; // Stay high for this cycle only
        end
      endcase
    end
  end

endmodule
