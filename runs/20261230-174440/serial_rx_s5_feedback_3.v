module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg        data [3:0],
  output wire       done
);

  // State encoding: 
  // 2'b00 = IDLE
  // 2'b01 = SHIFTING (capturing bits)
  // 2'b10 = DONE_PULSE (pulse high for one cycle)
  
  reg [1:0] state;
  reg [1:0] bit_count;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 2'b00;
      bit_count <= 2'b00;
      data <= 4'd0;
    end else begin
      case (state)
        2'b00: // IDLE
          if (start) begin
            state <= 2'b01;
            bit_count <= 2'b00;
            data <= 4'd0;
          end

        2'b01: // SHIFTING
          bit_count <= bit_count + 1'b1;
          data <= {in, data[3:1]};
          
          if (bit_count == 3) begin
            // This is the clock edge where we capture the 4th bit (bits 0-2 were captured previously).
            // After this edge, we need to pulse 'done' for exactly one cycle.
            state <= 2'b10;
          end

        2'b10: // DONE_PULSE
          state <= 2'b00;
          // We do not reset data here so it holds the value until next message.
          // The pulse ends naturally as we return to IDLE (state 00) and done becomes 0.

        default:
          state <= 2'b00;
          bit_count <= 2'b00;
      endcase
    end
  end

  assign done = (state == 2'b10);

endmodule
