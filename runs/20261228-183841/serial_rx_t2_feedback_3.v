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
      data  <= 4'd0;
      done  <= 1'b0;
    end else begin
      case (state)
        2'd0: // IDLE
          if (start)
            state <= 2'd1;
          else
            state <= 2'd0;

        2'd1: // Received START, waiting for MSB
          state <= 2'd2;

        2'd2: // Received MSB
          data[3] <= in;
          state   <= 2'd3;

        2'd3: // Received bit 1
          data[2] <= in;
          state   <= 2'd4;

        2'd4: // Received bit 2
          data[1] <= in;
          state   <= 2'd5;

        2'd5: // Received LSB, message complete
          data[0] <= in;
          done    <= 1'b1;
          state   <= 2'd0; // Return to IDLE on same cycle as last bit capture

        default:
          state <= 2'd0;
      endcase
    end
  end

endmodule
