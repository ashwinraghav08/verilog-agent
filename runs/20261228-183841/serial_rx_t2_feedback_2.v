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
      state <= 3'd0;
      data  <= 4'd0;
      done  <= 1'b0;
    end else begin
      case (state)
        0: // IDLE
          if (start)
            state <= 1;
          else
            state <= 0;

        1: // Received START, waiting for MSB
          state <= 2;

        2: // Received MSB
          data[3] <= in;
          state   <= 3;

        3: // Received bit 1
          data[2] <= in;
          state   <= 4;

        4: // Received bit 2
          data[1] <= in;
          state   <= 5;

        5: // Received LSB, message complete
          data[0] <= in;
          done    <= 1'b1;
          state   <= 0; // Return to IDLE on same cycle as last bit capture

        default:
          state <= 0;
      endcase
    end
  end

endmodule
