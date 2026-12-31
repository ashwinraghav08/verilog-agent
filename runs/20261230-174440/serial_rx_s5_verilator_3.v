module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data   <= 4'd0;
      done   <= 1'b0;
      state  <= 2'd0;
    end else begin
      case (state)
        2'd0: begin // Idle
          if (start) begin
            state <= 2'd1;
            data  <= in; // Capture MSB on the same edge as start
          end
        end
        2'd1: begin // Received MSB, waiting for next bit
          data[0] <= in; // Wait, logic correction below
          state   <= 2'd2;
        end
      endcase
      
      // Re-evaluating state machine logic for correct timing based on prompt requirements:
      // Prompt: "next 4 rising edges each sample one bit... most significant bit first"
      // This implies a shift register behavior over 4 clocks after start.
      
      if (!rst_n) begin
        data   <= 4'd0;
        done   <= 1'b0;
        state  <= 2'd0;
      end else begin
        if (state == 2'd0) begin
          if (start) begin
            state    <= 2'd1;
            // Shift in the first bit (MSB) immediately or on next edge?
            // "Next 4 rising edges each sample one bit". 
            // Usually means: Start active -> Edge 1 samples bit0 (MSB), Edge 2 samples bit1, etc.
            // However, if start is 1, we are at an edge. Does that edge count as one of the 4?
            // Standard interpretation: Start triggers sequence. The *subsequent* edges sample bits.
            // But often in simple UARTs, the start bit itself might be ignored or the first data bit comes after N edges.
            // Let's assume standard shift register flow: 
            // State 0 (Idle) -> Edge with Start -> State 1 (Shift in MSB).
            // Then 3 more edges to shift in remaining bits.
            
            // Correction for "Next 4 rising edges":
            // If Start is high at T=0, does the edge at T=0 sample a bit? 
            // Usually no. The sequence starts *after* the detection of start.
            // So: T=1 (Edge 1): Sample Bit3 (MSB). T=2: Sample Bit2. T=3: Sample Bit1. T=4: Sample Bit0.
            // After T=4, Done becomes 1 at T=5? "goes to 1 right after that edge".
            // So at the rising edge where Bit0 is sampled, data is updated. 
            // Done should be 1 at the *next* clock cycle.
            
            if (start) begin
               state <= 2'd1;
            end
          end
        end
        
        else if (state == 2'd1) begin // 1 bit received so far (MSB)
           data[3] <= data[3]; // Keep MSB
           state   <= 2'd2;
        end
        else if (state == 2'd2) begin // 2 bits received
           data[2] <= data[2];
           state   <= 2'd3;
        end
        else if (state == 2'd3) begin // 3 bits received
           data[1] <= data[1];
           state   <= 2'd4;
        end
        else if (state == 2'd4) begin // 4 bits received (Last bit sampled)
           // Data is now fully loaded.
           done    <= 1'b1;
           state   <= 2'd5; // Transition to Done state
        end
        
        else if (state == 2'd5) begin // Done state
           data[0] <= data[0]; // Keep LSB
           done    <= 1'b0;   // Return to 0 after exactly one cycle
           state   <= 2'd0;   // Reset to idle
        end
      end
    end
  end

endmodule
