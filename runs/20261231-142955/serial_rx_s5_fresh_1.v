module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state;
  
  // State encoding: 0 = idle, 1 = collecting bit 0 (MSB), 
  //                  2 = collecting bit 1, 
  //                  3 = collecting bit 2, 
  //                  4 = collecting bit 3 (LSB)
  localparam STATE_IDLE = 2'b00;
  localparam STATE_BIT0 = 2'b01;
  localparam STATE_BIT1 = 2'b10;
  localparam STATE_BIT2 = 2'b11;
  localparam STATE_DONE = 2'b10; // Reusing a state for the final collection phase logic

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= STATE_IDLE;
    else
      case (state)
        STATE_IDLE:
          if (start)
            state <= STATE_BIT0;
          else
            state <= STATE_IDLE;

        STATE_BIT0:
          data[3] <= in;
          state <= STATE_BIT1;

        STATE_BIT1:
          data[2] <= in;
          state <= STATE_BIT2;

        STATE_BIT2:
          data[1] <= in;
          state <= STATE_BIT3;

        STATE_BIT3:
          data[0] <= in;
          state <= STATE_DONE;
      endcase
  end

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      done <= 1'b0;
    else if (state == STATE_DONE) // This block executes on the clock edge where we just finished bit 3
      done <= 1'b1;
    else
      done <= 1'b0;
  end

endmodule
