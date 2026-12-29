module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state;

  parameter IDLE = 2'b00;
  parameter RX   = 2'b01;
  parameter DONE = 2'b10;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      data  <= 4'd0;
      done  <= 0;
    end else begin
      case (state)
        IDLE: begin
          if (start)
            state <= RX;
          else
            state <= IDLE;
        end

        RX: begin
          if (!done)
            data <= {data[2:0], in};
          else
            state <= DONE;
        end

        DONE: begin
          done  <= 1;
          state <= IDLE;
        end
      endcase
    end
  end

endmodule
