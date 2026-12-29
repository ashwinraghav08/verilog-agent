module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state;

  // State encoding
  parameter IDLE = 0;
  parameter BIT_0 = 1;
  parameter BIT_1 = 2;
  parameter BIT_2 = 3;
  parameter DONE = 4;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      data  <= 4'b0;
      done  <= 1'b0;
    end else begin
      case (state)
        IDLE: begin
          if (start) begin
            state <= BIT_0;
            data  <= 4'b0; // Reset data for new message
          end
        end
        BIT_0: begin
          state <= BIT_1;
          data  <= {data[3:0], in}; // Shift in LSB, MSB first means we shift left and append
          done  <= 1'b0;
        end
        BIT_1: begin
          state <= BIT_2;
          data  <= {data[3:0], in};
          done  <= 1'b0;
        end
        BIT_2: begin
          state <= DONE;
          data  <= {data[3:0], in};
          done  <= 1'b1;
        end
        DONE: begin
          state <= IDLE;
          done  <= 1'b0;
          // Data remains stable here until next start pulse
        end
      endcase
    end
  end

endmodule
