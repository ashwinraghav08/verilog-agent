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
      data   <= 4'b0;
      done   <= 0;
    end
    else begin
      if (start) begin
        // Start of a new message: Reset state machine, capture first bit (MSB)
        data   <= {in, 3'h0}; // First bit goes to MSB
        done   <= 0;
      end
      else if (data[3] === 1'b1 && data[2] === 1'b0 && data[1] === 1'b0 && data[0] === 1'b0) begin
        // State: Received MSB. Shift left to make room for next bit.
        data   <= {data[2], in, 2'h0};
      end
      else if (data[3] === 1'b1 && data[2] === 1'b1 && data[1] === 1'b0 && data[0] === 1'b0) begin
        // State: Received MSB and Bit2. Shift left.
        data   <= {data[1], in, 1'h0};
      end
      else if (data[3] === 1'b1 && data[2] === 1'b1 && data[1] === 1'b1 && data[0] === 1'b0) begin
        // State: Received MSB, Bit2, Bit1. Shift left. Capture LSB next.
        data   <= {data[0], in};
        done   <= 1; // Set done high immediately after capturing the last bit
      end
      else if (done === 1) begin
        // State: Done is high for exactly one cycle, then return to idle.
        data   <= 4'b0;
        done   <= 0;
      end
    end
  end

endmodule
