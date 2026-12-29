module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state_cnt; // Counts bits received (0 to 3)
  reg       idle;      // Tracks if module is in idle state

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data <= 4'd0;
      done <= 0;
      state_cnt <= 3'd0;
      idle <= 1;
    end else begin
      // Check for start condition on rising edge of clk
      if (idle && start) begin
        state_cnt <= 3'd0;
        data <= 4'd0;
        done <= 0;
        idle <= 0;
      end else if (!idle) begin
        // Sample bits only while not in the final cycle of reception
        if (state_cnt < 3'd3) begin
          data[3 - state_cnt] <= in;
          state_cnt <= state_cnt + 1'b1;
        end else begin
          // Last bit sampled, transition to done state
          done <= 1;
          idle <= 1;
          state_cnt <= 3'd0;
        end
      end
    end
  end

endmodule
