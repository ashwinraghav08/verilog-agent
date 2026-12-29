module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state;
  
  // State encoding
  // 0: IDLE
  // 1: START detected (waiting for bit 0)
  // 2: Bit 0 received (waiting for bit 1)
  // 3: Bit 1 received (waiting for bit 2)
  // 4: Bit 2 received (waiting for bit 3)
  // 5: Bit 3 received (done state)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 3'd0;
      data  <= 4'd0;
      done  <= 1'b0;
    end else begin
      case (state)
        3'd0: // IDLE
          if (start)
            state <= 3'd1;
          else
            state <= 3'd0;

        3'd1: // Received start, waiting for MSB
          state <= 3'd2;

        3'd2: // Received MSB
          data[3] <= in;
          state   <= 3'd3;

        3'd3: // Received bit 1
          data[2] <= in;
          state   <= 3'd4;

        3'd4: // Received bit 2
          data[1] <= in;
          state   <= 3'd5;

        3'd5: // Received LSB, message complete
          data[0] <= in;
          done    <= 1'b1;
          state   <= 3'd0; // Return to IDLE on same cycle as last bit capture

        default:
          state <= 3'd0;
      endcase
    end
  end

endmodule
