module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state;
  
  // State encoding: 0 = Idle, 1 = Bit 0, 2 = Bit 1, 3 = Bit 2, 4 = Bit 3 (Done)
  parameter IDLE = 2'b00;
  parameter BIT0 = 2'b01;
  parameter BIT1 = 2'b10;
  parameter BIT2 = 2'b11;
  parameter DONE = 2'b10; // Reusing a value, logic handles distinct states via counter or explicit bits
  
  // Let's use a 3-bit state for clarity: 0=Idle, 1=Bit0, 2=Bit1, 3=Bit2, 4=Bit3
  reg [2:0] sm_state;
  
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      sm_state <= IDLE;
    else
      case (sm_state)
        IDLE: begin
          if (start)
            sm_state <= BIT0;
          else
            sm_state <= IDLE;
        end
        BIT0: begin
          data[3] <= in;
          sm_state <= BIT1;
        end
        BIT1: begin
          data[2] <= in;
          sm_state <= BIT2;
        end
        BIT2: begin
          data[1] <= in;
          sm_state <= BIT3;
        end
        BIT3: begin
          data[0] <= in;
          sm_state <= DONE_STATE;
        end
        default:
          sm_state <= IDLE;
      endcase
  end

  // Redefine parameters for clarity in state assignment above
  localparam IDLE = 3'b000;
  localparam BIT0 = 3'b001;
  localparam BIT1 = 3'b010;
  localparam BIT2 = 3'b011;
  localparam BIT3 = 3'b100;
  localparam DONE_STATE = 3'b101;

  assign done = (sm_state == DONE_STATE);

endmodule
