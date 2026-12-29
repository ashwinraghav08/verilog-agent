module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= 3'd0;
    else begin
      case (state)
        3'd0: begin // Idle
          if (start)
            state <= 3'd1;
          data <= 4'd0;
          done  <= 1'b0;
        end
        3'd1: state <= 3'd2;
        3'd2: state <= 3'd3;
        3'd3: state <= 3'd4;
        3'd4: begin // Just received the 4th bit. 
                   // On the NEXT clock edge, we will reset state to 0 and set done=1 for this cycle?
                   // No, the requirement says: "done is 0 until the 4th bit is sampled, goes to 1 right after that edge".
                   // This implies the sampling of the 4th bit happens on an edge, and immediately (on the same edge or next?) done becomes 1.
                   // Interpretation: 
                   // Cycle N: Sample 4th bit. State transitions from 3 to 4.
                   // Output 'done' needs to be 1 starting at the end of Cycle N (or beginning of N+1?).
                   // "goes to 1 right after that edge" usually implies the value becomes 1 in the cycle following the sampling edge, 
                   // OR it means the state representing "done" is active for one cycle.
                   // Let's assume standard synchronous logic: The state change happens on the rising edge.
                   // If we are in state 3'd4 at the end of a cycle, 'done' should be 1 during that cycle? 
                   // But the requirement says "goes to 1 right after that edge". 
                   // Let's model it as: Sample 4th bit -> Next Cycle State becomes 'DoneState' (where done=1) -> Next Cycle State becomes Idle.
                   // Wait, simpler interpretation: 
                   // Edge 1 (Start): Start sampling.
                   // Edge 2: Sample bit 3.
                   // Edge 3: Sample bit 2.
                   // Edge 4: Sample bit 1 (MSB). At this point data is complete.
                   // "done goes to 1 right after that edge". This implies done=1 in the cycle immediately following the 4th sampling edge.
                   // "stays 1 for exactly one clock cycle, then returns to 0".
                   // So: 
                   // State 0 (Idle) -> ... -> Sample Bit 3 (State 2) -> Sample Bit 2 (State 3) -> Sample Bit 1 (State 4).
                   // In State 4 (which is entered on the rising edge after sampling bit 1): done=1.
                   // On the next rising edge, transition to Idle (State 0), and done becomes 0.
                   
                   // Let's adjust the state machine:
                   // State 0: Idle
                   // State 1: Received MSB (Bit 3)
                   // State 2: Received Bit 2
                   // State 3: Received Bit 1
                   // State 4: Done flag active (entered after receiving last bit)
                   
                   if (state == 3'd3 && in) begin 
                      // Actually, we just need to track the count.
                   end
        endcase
    end
  end

endmodule
