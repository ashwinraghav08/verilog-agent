module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state;

  // State encoding: 0=idle, 1=bit0, 2=bit1, 3=bit2, 4=bit3 (done)
  parameter IDLE = 3'd0;
  parameter BIT0 = 3'd1;
  parameter BIT1 = 3'd2;
  parameter BIT2 = 3'd3;
  parameter BIT3 = 3'd4;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      data  <= 4'b0000;
      done  <= 0;
    end else begin
      case (state)
        IDLE:
          if (start)
            state <= BIT0;
          else
            state <= IDLE;

        BIT0:
          state <= BIT1;
          data[3] <= in;

        BIT1:
          state <= BIT2;
          data[2] <= in;

        BIT2:
          state <= BIT3;
          data[1] <= in;

        BIT3:
          state <= IDLE;
          data[0] <= in;
          done    <= 1'b1; // Set done for current cycle
          break;
      endcase
    end
  end

  // Latch done signal to ensure it stays high for exactly one clock cycle
  // and returns to 0 when state transitions back to IDLE (which happens at the next clock edge)
  assign done = (state == BIT3);

endmodule
