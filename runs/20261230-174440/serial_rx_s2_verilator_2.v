module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state; // 0: Idle, 1: Sampling MSB, 2: Sampling Bit 1, 3: Sampling Bit 2, 4: Sampling LSB (done)
  reg [3:0] data_reg;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state   <= 0;
      data    <= 0;
      done    <= 1'b0; // Drive wire via a separate logic block, but here we just ensure it's handled correctly by assigning to a reg then driving the wire, OR using a combinatorial assign for 'done'. 
                       // Actually, since 'done' is a wire, we cannot assign to it in an always block.
                       // We must drive it in a combinatorial block or use an intermediate reg.
    end
    else begin
      case (state)
        0: begin // Idle state
          if (start) begin
            state   <= 1;
            data    <= 4'b0000;
            done    <= 1'b0;
          end
        end
        1: begin // Sampling MSB
          data[3] <= in;
          state   <= 2;
        end
        2: begin // Sampling Bit 1
          data[2] <= in;
          state   <= 3;
        end
        3: begin // Sampling Bit 2
          data[1] <= in;
          state   <= 4;
        end
        4: begin // Sampling LSB (Last bit)
          data[0] <= in;
          state   <= 5; // Transition to 'done' state
        end
        default: state <= 0;
      endcase
    end
  end

  // Drive the wire 'done' based on state
  assign done = (state == 5) ? 1'b1 : 1'b0;

endmodule
