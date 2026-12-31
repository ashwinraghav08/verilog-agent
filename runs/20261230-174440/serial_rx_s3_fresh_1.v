module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state; // 0: Idle, 1: Bit3, 2: Bit2, 3: Bit1, 4: Bit0 (Done pulse)

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 0;
      data  <= 4'b0;
      done  <= 0;
    end
    else begin
      case (state)
        0: // Idle
          if (start) begin
            state <= 1;
            data  <= 4'b0; // Clear data on start just in case, though requirements say "data must not change after that until next message" 
                            // implying it holds value. But usually on start we clear or overwrite the first bit.
                            // Requirement: "When rst_n is 0... resets to 0". "While idle, if start is 1... a message begins."
                            // If data holds old value, the first new bit overwrites MSB? 
                            // Let's assume standard behavior: First bit received becomes MSB.
            done  <= 0;
          end
          else begin
            state <= 0;
            done  <= 0;
          end

        1: // Sample MSB (Bit 3)
          data  <= {in, data[2:0]}; // Shift left, new bit at LSB? No. 
                                     // If we shift left: {data[3], in}. 
                                     // But this is the FIRST bit. It should end up at MSB (index 3).
                                     // So effectively: data = {in, 0, 0, 0};
          state <= 2;
          done  <= 0;

        2: // Sample Bit 2
          data  <= {data[3], in, 2'b0}; // Shift existing up, new bit at index 2
          state <= 3;
          done  <= 0;

        3: // Sample Bit 1
          data  <= {data[3:2], in, 1'b0}; // Shift existing up, new bit at index 1
          state <= 4;
          done  <= 0;

        4: // Sample LSB (Bit 0) & Set Done
          data  <= {data[3:1], in};        // Shift existing up, new bit at index 0
          state <= 5;                      // Go to a temporary 'Done' state
          done  <= 1;

        5: // Pulse Done for one cycle, then return to Idle
          state <= 0;
          done  <= 0;

        default:
          state <= 0;
          done  <= 0;
      endcase
    end
  end

endmodule
