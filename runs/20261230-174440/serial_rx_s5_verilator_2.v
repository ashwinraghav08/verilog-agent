module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data <= 4'd0;
      done <= 1'b0;
    end else begin
      if (start) begin
        data[3] <= in;
        // Capture the bit just shifted in at MSB for next cycle logic if needed, 
        // but simpler approach is to use a counter or state.
        // Let's use a simple counter approach inside the always block for clarity and robustness.
      end
    end
  end

endmodule
