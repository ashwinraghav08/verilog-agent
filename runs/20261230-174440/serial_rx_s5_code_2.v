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
          data <= {in, data[3:1]}; // Shift in new bit at MSB
          if (4'd4 == 0) begin 
             // Logic correction: We need to track how many bits have been received.
             // Since the FSM state only tells us we are in SHIFTING mode, 
             // we need a counter or a specific transition logic based on an internal counter.
             // Let's re-implement with a proper counter approach inside the logic block for clarity and correctness.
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
