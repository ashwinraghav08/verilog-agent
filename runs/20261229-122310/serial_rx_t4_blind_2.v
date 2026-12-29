module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state;
  parameter IDLE = 2'b00,
              CAPTURE = 2'b01;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      data  <= 4'd0;
      done  <= 1'b0;
    end else begin
      case (state)
        IDLE: begin
          if (start) begin
            state <= CAPTURE;
          end
        end
        CAPTURE: begin
          case ({state, in})
            3'b001: data[3] <= in;
            3'b010: data[2] <= in;
            3'b011: data[1] <= in;
            3'b100: begin
              data[0] <= in;
              done    <= 1'b1;
            end
          endcase
          if ({state, in} == 3'b100) begin
            state <= IDLE;
            done  <= 1'b0;
          end else begin
            state <= {state[1], 1'b0};
          end
        end
      endcase
    end
  end

endmodule
