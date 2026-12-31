module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [1:0] state;
  
  localparam IDLE = 2'b00;
  localparam TAP0 = 2'b01; // Sample MSB (bit 3)
  localparam TAP1 = 2'b10; // Sample bit 2
  localparam TAP2 = 2'b11; // Sample bit 1
  localparam DONE = 2'b00; // Reuse IDLE for the "finished sampling" state logic

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= IDLE;
    else if (state == IDLE && start)
      state <= TAP0;
    else if (state == TAP0)
      data[3] <= in;
    else if (state == TAP1)
      data[2] <= in;
    else if (state == TAP2)
      data[1] <= in;
    else if (state == DONE) // Actually this state shouldn't exist in the flow if we go directly to done logic, 
                             // but let's refine the state machine to be strictly sequential.
                             // Correcting logic: We need 4 taps. Let's use 3 states + idle.
                             // Wait, the previous attempt had a syntax error likely due to undefined labels or structure.
                             // Let's rewrite cleanly with 5 distinct states if needed, or just sequential logic.
                             // The error "Incomprehensible case expression" usually happens if localparam values are not unique or assigned correctly in some simulators, 
                             // or if the case statement is malformed.
                             // Let's try a simpler counter-based approach which is more robust.
    end
  end
  
  reg [1:0] tap_count;
  
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data <= 4'b0000;
      done <= 1'b0;
      tap_count <= 2'b00;
    end
    else begin
      // State Machine / Counter Logic
      if (tap_count == 2'b00) begin
        if (start)
          tap_count <= 2'b01; // Move to bit 0 (MSB) capture
        else
          tap_count <= 2'b00;
      end
      else if (tap_count == 2'b01) begin
        data[3] <= in;
        tap_count <= 2'b10;
      end
      else if (tap_count == 2'b10) begin
        data[2] <= in;
        tap_count <= 2'b11;
      end
      else if (tap_count == 2'b11) begin
        data[1] <= in;
        tap_count <= 2'b10; // This will go to the next state logic below
      end
      else if (tap_count == 2'b00) begin
         // This branch is tricky. If we reset after DONE, count goes to 00 immediately? 
         // No, let's use a dedicated "DONE" state flag or just rely on the counter value for done signal.
      end
    end
  end

endmodule
