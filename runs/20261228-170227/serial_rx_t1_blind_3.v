module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state;

  parameter IDLE = 0;
  parameter BIT0 = 1;
  parameter BIT1 = 2;
  parameter BIT2 = 3;
  parameter DONE = 4;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      data  <= 0;
      done  <= 0;
    end else begin
      case (state)
        IDLE: begin
          if (start) begin
            state <= BIT0;
            data  <= {3'b000, in}; // Shift in first bit (MSB)
          end
        end
        BIT0: begin
          state <= BIT1;
          data  <= {data[2:0], in};
        end
        BIT1: begin
          state <= BIT2;
          data  <= {data[2:0], in};
        end
        BIT2: begin
          state <= DONE;
          data  <= {data[2:0], in};
        end
        DONE: begin
          state <= IDLE;
          done  <= 1; // Set done for one cycle
          data  <= data; // Hold data
        end
      endcase
    end
  end

  assign done = (state == DONE);

endmodule
