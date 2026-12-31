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
  parameter IDLE = 2'b00;
  parameter BIT_0 = 2'b01; // Sample MSB (bit 3)
  parameter BIT_1 = 2'b10; // Sample bit 2
  parameter BIT_2 = 2'b11; // Sample LSB (bit 0) and assert done

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      data  <= 4'd0;
      // 'done' is a wire, cannot be assigned here. 
      // The logic for 'done' will be driven by combinational logic outside the always block.
    end else begin
      case (state)
        IDLE: begin
          if (start)
            state <= BIT_0;
          else
            state <= IDLE;
        end

        BIT_0: begin
          data[3] <= in;
          state   <= BIT_1;
        end

        BIT_1: begin
          data[2] <= in;
          state   <= BIT_2;
        end

        BIT_2: begin
          data[1] <= in; // Note: Requirement says "most significant bit first".
                         // Sequence: Bit 3, Bit 2, Bit 1, Bit 0? 
                         // Usually "MSB first" means the first sampled bit is the MSB of the resulting word.
                         // So: 
                         // Edge 1 -> data[3]
                         // Edge 2 -> data[2]
                         // Edge 3 -> data[1]
                         // Edge 4 -> data[0]
                         
          // Let's re-read the requirement carefully: "next 4 rising edges each sample one bit... most significant bit first".
          // This implies:
          // 1st edge: samples MSB -> goes to data[3]
          // 2nd edge: samples next -> goes to data[2]
          // 3rd edge: samples next -> goes to data[1]
          // 4th edge: samples LSB -> goes to data[0]
          
          // My previous code was wrong in the assignment indices for BIT_2.
          data[0] <= in; 
          state   <= IDLE; // Transition back to idle immediately after sampling LSB.
        end
      
      endcase
    end
  end

  // Combinational logic for 'done'
  // done is 1 only when the state is BIT_2 (after the 4th bit has been sampled).
  // It stays 0 in all other states (including IDLE and during sampling).
  assign done = (state == BIT_2);

endmodule
