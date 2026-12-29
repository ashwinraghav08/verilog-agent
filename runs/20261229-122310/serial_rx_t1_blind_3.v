module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [3:0] count;
  reg       state_idle;
  reg       state_capturing;
  reg       state_done;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state_idle <= 1;
      state_capturing <= 0;
      state_done <= 0;
      count <= 3'd0;
      data <= 4'd0;
    end else begin
      if (state_idle) begin
        if (start) begin
          state_idle <= 0;
          state_capturing <= 1;
          state_done <= 0;
          count <= 3'd0;
          data <= 4'd0;
        end
      end else if (state_capturing) begin
        if (count < 3'd3) begin
          data[count] <= in;
          count <= count + 1;
        end else begin
          state_capturing <= 0;
          state_done <= 1;
          count <= 3'd4; // Hold value, just for safety
        end
      end else if (state_done) begin
        state_idle <= 1;
        state_done <= 0;
        count <= 3'd0;
        // data holds its last value here as required
      end
    end
  end

  assign done = state_done;

endmodule
