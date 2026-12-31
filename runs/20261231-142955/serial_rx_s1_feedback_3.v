module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state;
  reg [3:0] bit_count;

  parameter IDLE   = 3'b000;
  parameter SHIFT_1 = 3'b001; // Sample MSB (bit 3)
  parameter SHIFT_2 = 3'b010; // Sample Bit 2
  parameter SHIFT_3 = 3'b011; // Sample Bit 1
  parameter DONE   = 3'b100;  // State where done=1

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      bit_count <= 4'd0;
      data   <= 4'd0;
    end else begin
      case (state)
        IDLE: begin
          if (start) begin
            state <= SHIFT_1;
            bit_count <= 4'd0;
            data   <= 4'd0;
          end else begin
            state <= IDLE;
          end
        end

        SHIFT_1: begin // Sample MSB
          data[3] <= in;
          state <= SHIFT_2;
          bit_count <= bit_count + 1'b1;
        end

        SHIFT_2: begin // Sample Bit 2
          data[2] <= in;
          state <= SHIFT_3;
          bit_count <= bit_count + 1'b1;
        end

        SHIFT_3: begin // Sample Bit 1
          data[1] <= in;
          state <= DONE; // Transition to done state after sampling this bit? 
                         // No, we still need to sample the LSB (Bit 0).
          // Correction: We have sampled MSB(3), B2(2), B1(1). We need one more for B0(0).
        end
      endcase
      
      // This manual state machine is getting messy. Let's use a counter for simplicity and correctness.
    end
    
    // Drive 'done' based on state
    assign done = (state == DONE);

  end

endmodule
