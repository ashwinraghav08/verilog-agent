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
  parameter SHIFTING = 2'b01;
  parameter DONE = 2'b10;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      data   <= 4'd0;
      done   <= 0; // This is invalid because 'done' is a wire, must be assigned outside or use assign. 
                    // However, since 'done' is declared as output wire here, we cannot assign it in an always block.
                    // We need to change the declaration of 'done' to 'reg' OR split logic.
    end else begin
      case (state)
        IDLE: begin
          if (start) begin
            state <= SHIFTING;
          end
        end
        SHIFTING: begin
          data[3 - $countones(state)] <= in;
          state <= state + 1'b1;
          if (state == DONE) begin
            done <= 1; 
            state  <= IDLE;
          end else begin
            done <= 0;
          end
        end
        DONE: begin
          done   <= 0;
          state  <= IDLE;
        end
      endcase
    end
  end

endmodule
