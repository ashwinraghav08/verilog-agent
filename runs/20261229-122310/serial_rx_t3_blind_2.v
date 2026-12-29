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
  // 0: Idle
  // 1: Received Start (waiting for MSB)
  // 2: Received 1st bit (LSB of message)
  // 3: Received 2nd bit
  // 4: Received 3rd bit
  // 5: Received 4th bit (MSB of message) - transition to done

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 0;
      data  <= 4'b0000;
      done  <= 0;
    end else begin
      case (state)
        0: begin
            if (start) begin
                state <= 1;
            end
        end

        1: begin // Start detected, now sample MSB
            data <= {in, data[3:1]}; // Shift in new bit at MSB position
            state <= 2;
        end

        2: begin // Sample 2nd bit (MSB-1)
            data <= {in, data[3:2]};
            state <= 3;
        end

        3: begin // Sample 3rd bit (MSB-2)
            data <= {in, data[3:3]};
            state <= 4;
        end

        4: begin // Sample 4th bit (LSB)
            data <= {in, data[3:4]}; // Shift in LSB
            state <= 5;
            
            // Set done high for this cycle only
            done <= 1;
        end

        5: begin // Done is high, return to idle next cycle
            state <= 0;
            done  <= 0;
        end

        default: begin
            state <= 0;
            data  <= 4'b0000;
            done  <= 0;
        end
      endcase
    end
  end

endmodule
