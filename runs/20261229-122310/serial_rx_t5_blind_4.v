module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state;

  parameter IDLE = 2'b00;
  parameter BIT0 = 2'b01; // MSB
  parameter BIT1 = 2'b10;
  parameter BIT2 = 2'b11; // LSB

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      data  <= 4'd0;
      done  <= 0;
    end else begin
      case (state)
        IDLE: begin
          if (start) begin
            state <= BIT0;
          end
        end
        BIT0: begin
          data[3] <= in;
          state   <= BIT1;
        end
        BIT1: begin
          data[2] <= in;
          state   <= BIT2;
        end
        BIT2: begin
          data[1] <= in;
          state   <= IDLE;
          done     <= 1;
        end
      endcase
    end
  end

endmodule
