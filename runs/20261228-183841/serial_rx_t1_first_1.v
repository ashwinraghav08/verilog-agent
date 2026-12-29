module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state; // 0: Idle, 1: Sample Bit 3, 2: Sample Bit 2, 3: Sample Bit 1, 4: Sample Bit 0 (Done)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 3'd0;
      data  <= 4'd0;
      done  <= 1'b0;
    end else begin
      case (state)
        3'd0: // Idle
          if (start)
            state <= 3'd1;
          else
            state <= 3'd0;
          
        3'd1: // Sample MSB
          data[3] <= in;
          state   <= 3'd2;

        3'd2: // Sample Bit 2
          data[2] <= in;
          state   <= 3'd3;

        3'd3: // Sample Bit 1
          data[1] <= in;
          state   <= 3'd4;

        3'd4: // Sample LSB and set done
          data[0] <= in;
          done    <= 1'b1;
          state   <= 3'd5; // Transition to a temporary state to clear done next cycle
      endcase
    end
  end

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      done <= 1'b0;
    else if (state == 3'd4)
      done <= 1'b0; // Clear done after the cycle where it was set
    else
      done <= 1'b0; // Ensure done stays 0 in all other states
  end

endmodule
