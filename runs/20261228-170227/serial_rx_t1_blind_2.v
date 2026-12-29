module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state;

  // State encoding: 0 = IDLE, 1 = START_DETECTED, 2-4 = DATA_CAPTURE
  assign done = (state == 2) | (state == 3) | (state == 4);

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 0;
      data  <= 4'b0000;
    end else if (state == 0) begin
      if (start) begin
        state <= 1;
        data  <= 4'b0000; // Reset data on start detection
      end
    end else if (state == 1) begin
      // Sample MSB first (first bit after start)
      state <= 2;
      data  <= {data, in}; // Shift left and insert new bit at LSB
    end else if (state == 2) begin
      state <= 3;
      data  <= {data, in};
    end else if (state == 3) begin
      state <= 4;
      data  <= {data, in};
    end else if (state == 4) begin
      // One cycle of 'done' high, then return to idle
      state <= 0;
      data  <= 4'b0000; // Hold value until next message, but reset logic ensures stability
    end
  end

endmodule
