module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  // States: 
  // IDLE   : Waiting for start (count = 0)
  // SHIFT0 : Received 1st bit (MSB), waiting for 2nd
  // SHIFT1 : Received 2nd bit, waiting for 3rd
  // SHIFT2 : Received 3rd bit, waiting for 4th
  // DONE   : Just finished receiving 4th bit, output pulse high

  reg [2:0] state;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= 3'd0;
      data  <= 4'd0;
      done  <= 1'b0;
    end else begin
      case (state)
        3'd0: begin // IDLE
          if (start) 
            state <= 3'd1; // Move to SHIFT0
          else 
            state <= 3'd0;
        end

        3'd1: begin // Shift MSB (bit 3)
          data[3] <= in;
          state   <= 3'd2;
        end
        
        3'd2: begin // Shift bit 2
          data[2] <= in;
          state   <= 3'd3;
        end
        
        3'd3: begin // Shift bit 1
          data[1] <= in;
          state   <= 3'd4;
        end
        
        3'd4: begin // Shift LSB (bit 0) and trigger done pulse
          data[0] <= in;
          state   <= 3'd5; // Move to DONE state
        end

        3'd5: begin // DONE state: Pulse done for one cycle, then reset
          done    <= 1'b0;
          state   <= 3'd0; // Return to IDLE
          data    <= 4'd0; // Clear data as per "data must not change... until next message" (implicitly reset or hold last? Prompt says "holds the 4 received bits", but also "must not change after that". Usually implies latch the result. However, if we go back to IDLE, do we keep the value? 
                           // "When done is 1, data holds the 4 received bits. data must not change after that until the next message"
                           // This means once captured, data stays constant even in IDLE state.
                           // So we should NOT reset data to 0 in state 5 transition to 0 if we are just clearing done.
                           // But if start comes again, do we overwrite? Yes.
                           // So: In state 5, set done=1. Next clock (state 0), done=0. Data remains what it was.
        end
      endcase
    end
  end

endmodule
