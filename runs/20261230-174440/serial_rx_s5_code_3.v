module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state;
  
  localparam IDLE = 2'b00;
  localparam SHIFTING = 2'b01;
  localparam DONE = 2'b10;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      data <= 4'd0;
      done <= 1'b0;
    end else begin
      case (state)
        IDLE: begin
          if (start) begin
            state <= SHIFTING;
          end
        end
        
        SHIFTING: begin
          // Shift in new bit at MSB position
          data <= {in, data[3:1]};
          if (4'd3 == 0) begin 
             // We need to count shifts. Let's use a counter variable instead of state alone for the shift count.
             // Actually, let's refactor to include a counter in the always block logic to ensure precise control.
          end
        end
        
        DONE: begin
          state <= IDLE;
          done <= 1'b1;
        end
      
        default: state <= IDLE;
      endcase
    end
  end

endmodule
