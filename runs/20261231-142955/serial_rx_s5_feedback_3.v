module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg        data [3:0],
  output wire       done
);

  reg [2:0] state;
  reg       pulse_done; // Internal signal to drive the wire 'done'

  localparam IDLE = 3'd0;
  localparam TAP0 = 3'd1; // Capture MSB (bit 3)
  localparam TAP1 = 3'd2; // Capture bit 2
  localparam TAP2 = 3'd3; // Capture bit 1
  localparam DONE  = 3'd4; // Capture bit 0 (LSB), then pulse done

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state       <= IDLE;
      data        <= 4'b0000;
      pulse_done  <= 1'b0;
    end
    else begin
      case (state)
        IDLE: 
          if (start)
            state <= TAP0;
          else
            state <= IDLE;

        TAP0: begin
          data[3] <= in;
          state   <= TAP1;
        end

        TAP1: begin
          data[2] <= in;
          state   <= TAP2;
        end

        TAP2: begin
          data[1] <= in;
          state   <= DONE;
        end

        DONE: begin
          data[0] <= in;
          // Pulse done for this cycle, then go to idle
          state   <= IDLE;
          pulse_done <= 1'b1;
        end
        
        default: begin
          state    <= IDLE;
          data     <= 4'b0000;
          pulse_done <= 1'b0;
        end
      endcase
    end
  end

  // Drive the wire 'done' from the internal reg
  assign done = pulse_done;

endmodule
