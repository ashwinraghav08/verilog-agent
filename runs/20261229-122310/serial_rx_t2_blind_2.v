module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] count;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data   <= 4'b0000;
      count  <= 3'd0;
      done   <= 1'b0;
    end else begin
      if (start && count == 3'd0) begin
        data   <= in;     // Sample 1st bit (MSB)
        count  <= count + 1;
      end else if (count < 3'd3) begin
        data   <= {data[3:0], in}; // Shift left and sample next bit
        count  <= count + 1;
      end else begin
        done   <= 1'b1;    // Set done for exactly one cycle
        count  <= 3'd0;    // Reset counter for next message
      end
    end
  end

endmodule
