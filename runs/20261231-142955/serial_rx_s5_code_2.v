module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg        [3:0] data,
  output wire       done
);

  // State machine
  localparam IDLE = 2'b00;
  localparam BIT0 = 2'b01; // Shift MSB into bit 3
  localparam BIT1 = 2'b10; // Shift next bit into bit 2
  localparam BIT2 = 2'b11; // Shift next bit into bit 1
  localparam DONE = 2'b00; // Ready state (same as IDLE but for data capture)

  reg [1:0] state;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      data  <= 4'b0000;
      done  <= 1'b0;
    end
    else begin
      case (state)
        IDLE: 
          if (start)
            state <= BIT0;
          else
            state <= IDLE;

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
          state   <= DONE; // Capture last bit and enter done state
        end

        DONE: begin
          data[0] <= in;
          done    <= 1'b1; // Set done for this cycle
          state   <= IDLE; // Reset to idle for next clock edge
        end

        default: state <= IDLE;
      endcase
    end
  end

endmodule
