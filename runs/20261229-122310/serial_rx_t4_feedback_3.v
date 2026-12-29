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
  parameter IDLE = 3'd0;
  parameter BIT0 = 3'd1; // Sample MSB (in[3])
  parameter BIT1 = 3'd2; // Sample next bit (in[2])
  parameter BIT2 = 3'd3; // Sample next bit (in[1])
  parameter BIT3 = 3'd4; // Sample LSB (in[0]), then go to Done state
  parameter DONE  = 3'd5;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      data  <= 4'b0;
    end else begin
      case (state)
        IDLE: 
          if (start) begin
            state <= BIT0;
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
          state   <= BIT3;
        end
        
        BIT3: begin
          data[0] <= in;
          state   <= DONE;
        end
        
        DONE: begin
          state   <= IDLE;
        end
        
        default: begin
          state <= IDLE;
        end
      endcase
    end
  end

  // Output logic for 'done' (combinational)
  assign done = (state == DONE);

endmodule
