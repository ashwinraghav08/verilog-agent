`timescale 1ns/1ps
module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);
  localparam IDLE = 2'd0, RECEIVE = 2'd1, DONE = 2'd2;
  reg [1:0] state;
  reg [1:0] count;

  wire en = (state == RECEIVE);
  assign done = (state == DONE);

  // 1. state machine: which step are we on?
  always @(posedge clk)
    if (rst_n == 0) state <= IDLE;
    else case (state)
      IDLE:    if (start)      state <= RECEIVE;
      RECEIVE: if (count == 3) state <= DONE;
      default:                 state <= IDLE;
    endcase

  // 2. counter: how many bits so far?
  always @(posedge clk)
    if (rst_n == 0) count <= 0;
    else if (en)    count <= count + 1;
    else            count <= 0;

  // 3. shift register: collect the bits
  always @(posedge clk)
    if (rst_n == 0) data <= 0;
    else if (en)    data <= {data[2:0], in};
endmodule
