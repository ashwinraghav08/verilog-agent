module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg        [3:0] data,
  output wire       done
);

  reg [1:0] state;
  
  localparam STATE_IDLE = 2'b00;
  localparam STATE_BIT0 = 2'b01;
  localparam STATE_BIT1 = 2'b10;
  localparam STATE_BIT2 = 2'b11;
  localparam STATE_BIT3 = 2'b00; // LSB state, will transition to done

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= 2'd0;
    else
      case (state)
        2'd0: begin // Idle
          if (start)
            state <= 2'd1; // Start collecting MSB
          else
            state <= 2'd0;
        end

        2'd1: begin // Collecting Bit 0 (MSB)
          data[3] <= in;
          state <= 2'd2;
        end

        2'd2: begin // Collecting Bit 1
          data[2] <= in;
          state <= 2'd3;
        end

        2'd3: begin // Collecting Bit 2
          data[1] <= in;
          state <= 2'd4;
        end

        2'd4: begin // Collecting Bit 3 (LSB)
          data[0] <= in;
          state <= 2'd5; // Transition to done state
        end
        
        2'd5: begin // Done state, holds data for one cycle
          state <= 2'd0;
        end

        default: state <= 2'd0;
      endcase
  end

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      done <= 1'b0;
    else if (state == 2'd5) // If we just entered the done state (finished bit 3)
      done <= 1'b1;
    else
      done <= 1'b0;
  end

endmodule
