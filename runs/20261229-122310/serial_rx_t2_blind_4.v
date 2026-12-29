module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state_cnt; // 0: Idle, 1-4: Sampling
  reg [3:0] temp_data;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data     <= 4'd0;
      done     <= 0;
      state_cnt <= 3'd0;
    end else begin
      case (state_cnt)
        3'd0: // Idle
          if (start) begin
            temp_data <= 4'd0;
            state_cnt <= 3'd1;
          end
          done     <= 0;

        3'd1: // Sample MSB
          temp_data[3] <= in;
          state_cnt    <= 3'd2;

        3'd2: // Sample next bit
          temp_data[2] <= in;
          state_cnt    <= 3'd3;

        3'd3: // Sample next bit
          temp_data[1] <= in;
          state_cnt    <= 3'd4;

        3'd4: // Sample LSB and finish
          temp_data[0] <= in;
          data         <= temp_data;
          done         <= 1;
          state_cnt    <= 3'd0;
      endcase
    end
  end

endmodule
