module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state;

  // State Encoding:
  // 3'd0: Idle
  // 3'd1: Start detected, waiting for MSB
  // 3'd2: MSB captured, waiting for bit 2
  // 3'd3: Bit 2 captured, waiting for bit 1
  // 3'd4: Bit 1 captured, waiting for LSB
  // 3'd5: LSB captured, Data Valid (Done=1)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state   <= 3'd0;
      data    <= 4'b0;
    end else begin
      case (state)
        3'd0: begin // Idle
          if (start) begin
            state <= 3'd1;
          end
        end
        3'd1: begin // Start detected, capture MSB on next edge
          data[3] <= in;
          state    <= 3'd2;
        end
        3'd2: begin // Capture Bit 2
          data[2] <= in;
          state    <= 3'd3;
        end
        3'd3: begin // Capture Bit 1
          data[1] <= in;
          state    <= 3'd4;
        end
        3'd4: begin // Capture LSB
          data[0] <= in;
          state    <= 3'd5;
        end
        3'd5: begin // Data Ready, stay here for one cycle
          // Regardless of start signal, we must output done=1 for this cycle.
          // On the next clock edge, we will transition based on start.
          if (start) begin
            state <= 3'd0;
          end else begin
            state <= 3'd0;
          end
        end
      endcase
    end
  end

  assign done = (state == 3'd5);

endmodule
