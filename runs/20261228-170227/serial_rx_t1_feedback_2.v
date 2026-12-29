module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state;
  parameter S_IDLE = 3'b000;
  parameter S_1    = 3'b001; // Sample MSB
  parameter S_2    = 3'b010; // Sample 2nd bit
  parameter S_3    = 3'b011; // Sample 3rd bit
  parameter S_DONE = 3'b100; // State where done=1, waiting for next idle/start

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data   <= 4'b0;
      state  <= S_IDLE;
      done   <= 0; // Driven via assign below to avoid reg/wire conflict, but logic here ensures reset
    end else begin
      case (state)
        S_IDLE: begin
          if (start) begin
            state  <= S_1;
            data   <= 4'b0;
          end
        end
        S_1: begin
          data   <= {data[3:1], in};
          state  <= S_2;
        end
        S_2: begin
          data   <= {data[3:1], in};
          state  <= S_3;
        end
        S_3: begin
          data   <= {data[3:1], in};
          state  <= S_DONE;
        end
        S_DONE: begin
          state  <= S_IDLE;
        end
      endcase
    end
  end

  // Drive 'done' based on current state
  assign done = (state == S_DONE);

endmodule
