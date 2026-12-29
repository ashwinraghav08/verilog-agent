module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state_cnt;
  reg [3:0] temp_data;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state_cnt <= 3'd0;
      temp_data <= 4'd0;
      data      <= 4'd0;
      done      <= 0;
    end
    else begin
      case (state_cnt)
        3'd0: begin // Idle
          if (start) begin
            state_cnt <= 3'd1;
            temp_data <= 4'd0;
            data      <= 4'd0;
            done      <= 0;
          end
        end
        3'd1: begin // Capture MSB
          temp_data <= {in, temp_data[2:0]};
          state_cnt <= 3'd2;
          done      <= 0;
        end
        3'd2: begin // Capture 2nd bit
          temp_data <= {in, temp_data[2:0]};
          state_cnt <= 3'd3;
          done      <= 0;
        end
        3'd3: begin // Capture 3rd bit
          temp_data <= {in, temp_data[2:0]};
          state_cnt <= 3'd4;
          done      <= 0;
        end
        3'd4: begin // Capture LSB and set done
          temp_data <= {in, temp_data[2:0]};
          state_cnt <= 3'd5;
          done      <= 1;
        end
        3'd5: begin // Return to idle
          data      <= temp_data;
          state_cnt <= 3'd0;
          temp_data <= 4'd0;
          done      <= 0;
        end
        default: begin
          state_cnt <= 3'd0;
          temp_data <= 4'd0;
          done      <= 0;
        end
      endcase
    end
  end

endmodule
