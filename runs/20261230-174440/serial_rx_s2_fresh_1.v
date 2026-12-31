module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state; // 0: Idle, 1: Sampling MSB, 2: Sampling Bit 1, 3: Sampling Bit 2, 4: Sampling LSB
  reg [3:0] count; // To track remaining bits to sample

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state   <= 0;
      data    <= 0;
      done    <= 0;
      count   <= 4'd4;
    end
    else begin
      case (state)
        0: begin // Idle state
          if (start) begin
            state   <= 1;
            count   <= 4'd4;
            data    <= 4'b0000;
            done    <= 0;
          end
        end
        1, 2, 3, 4: begin // Sampling states
          if (state === 1) begin
            data[3] <= in;
            state   <= 2;
            count   <= 3'd3;
          end else if (state === 2) begin
            data[2] <= in;
            state   <= 3;
            count   <= 2'd2;
          end else if (state === 3) begin
            data[1] <= in;
            state   <= 4;
            count   <= 1'd1;
          end else if (state === 4) begin
            data[0] <= in;
            state   <= 0; // Return to idle
            done    <= 1; // Set done high
            count   <= 0;
          end
        end
      endcase
    end
  end

  always @(posedge clk) begin
    if (done) begin
      data <= 4'b0; // Hold the value for exactly one cycle, then reset to 0
      done  <= 0;   // Return done to 0 on next clock edge
    end
  end

endmodule
