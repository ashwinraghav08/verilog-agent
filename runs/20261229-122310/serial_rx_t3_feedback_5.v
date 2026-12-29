module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output reg        done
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
            temp_data <= {in, 3'b0}; // Load MSB immediately on start edge
            data      <= 4'd0;       // Reset data output during capture phase
            done      <= 0;
          end
        end
        3'd1: begin // Capture bit 2 (MSB is already loaded)
          temp_data <= {in, temp_data[2:0]};
          state_cnt <= 3'd2;
          done      <= 0;
        end
        3'd2: begin // Capture bit 3
          temp_data <= {in, temp_data[2:0]};
          state_cnt <= 3'd3;
          done      <= 0;
        end
        3'd3: begin // Capture bit 4 (LSB) and set done to 1 immediately
          temp_data <= {in, temp_data[2:0]};
          state_cnt <= 3'd4;
          done      <= 1; // Set done to 1 on this edge
        end
        3'd4: begin // Return to idle after one cycle (done stays 1 for this cycle)
          data      <= temp_data; // Update output data only now
          state_cnt <= 3'd0;
          temp_data <= 4'd0;
          done      <= 0;       // Set done to 0 on next edge
        end
        default: begin
          state_cnt <= 3'd0;
          temp_data <= 4'd0;
          data      <= 4'd0;
          done      <= 0;
        end
      endcase
    end
  end

endmodule
