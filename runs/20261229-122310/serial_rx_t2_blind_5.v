module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state;

  // State encoding
  // 2'b00: IDLE
  // 2'b01: BIT_0 (MSB)
  // 2'b10: BIT_1
  // 2'b11: BIT_2
  // 2'b00: BIT_3 (LSB) -> actually we need 5 states to handle the "done" pulse logic cleanly or use a counter approach.
  // Let's use a simple state machine with explicit states for clarity.
  
  parameter IDLE = 2'd0;
  parameter STATE_MSB = 2'd1;
  parameter STATE_BIT1 = 2'd2;
  parameter STATE_BIT2 = 2'd3;
  parameter STATE_BIT3 = 2'd4;
  parameter STATE_DONE = 2'd5;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      data   <= 4'd0;
      done   <= 1'b0;
    end else begin
      case (state)
        IDLE: 
          if (start) begin
            state <= STATE_MSB;
          end

        STATE_MSB: begin
          data[3] <= in;
          state   <= STATE_BIT1;
        end

        STATE_BIT1: begin
          data[2] <= in;
          state   <= STATE_BIT2;
        end

        STATE_BIT2: begin
          data[1] <= in;
          state   <= STATE_BIT3;
        end

        STATE_BIT3: begin
          data[0] <= in;
          state   <= STATE_DONE;
        end

        STATE_DONE: begin
          done    <= 1'b1;
          state   <= IDLE;
          // done will be 0 on the next clock cycle automatically as it's a wire driven by logic or we can drive it here and let it reset.
          // To ensure 'done' is exactly one cycle high, we drive it in this block but need to ensure it goes low next cycle.
          // Since 'done' is an output wire, we can assign it conditionally.
          // However, the requirement says "stays 1 for exactly one clock cycle".
          // If we are in STATE_DONE at time T, done=1. At next edge (T+1), we go to IDLE and done must be 0.
          // So we set done=1 here, and in the IDLE state (next cycle) we set done=0.
        end

        default: 
          state <= IDLE;
      endcase
    end
  end

  assign done = (state == STATE_DONE) ? 1'b1 : 1'b0;

endmodule
