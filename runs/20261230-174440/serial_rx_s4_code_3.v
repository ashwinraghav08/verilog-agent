module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state;

  parameter IDLE = 3'b000;
  parameter S1   = 3'b001; // Capture MSB (in[3])
  parameter S2   = 3'b010; // Capture bit 2 (in[2])
  parameter S3   = 3'b011; // Capture bit 1 (in[1])
  parameter S4   = 3'b100; // Capture LSB (in[0]) then set done

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state       <= IDLE;
      data        <= 4'd0;
      done        <= 1'b0;
    end else begin
      case (state)
        IDLE: begin
          if (start)
            state <= S1;
          else
            state <= IDLE;
        end

        S1: begin
          data[3] <= in;
          state   <= S2;
        end

        S2: begin
          data[2] <= in;
          state   <= S3;
        end

        S3: begin
          data[1] <= in;
          state   <= S4;
        end

        S4: begin
          data[0] <= in;
          state   <= IDLE;
          done    <= 1'b1;
        end

        default: begin
          state       <= IDLE;
          data        <= 4'd0;
          done        <= 1'b0;
        end
      endcase
    end
  end

endmodule
