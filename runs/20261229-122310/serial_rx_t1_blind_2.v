module serial_rx (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       start,
  input  wire       in,
  output reg  [3:0] data,
  output wire       done
);

  reg [2:0] state;

  localparam IDLE = 3'd0;
  localparam TAP1 = 3'd1;
  localparam TAP2 = 3'd2;
  localparam TAP3 = 3'd3;
  localparam DONE = 3'd4;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      data  <= 4'b0;
      done  <= 0;
    end else begin
      case (state)
        IDLE:
          if (start)
            state <= TAP1;
          else
            state <= IDLE;

        TAP1:
          state <= TAP2;

        TAP2:
          state <= TAP3;

        TAP3:
          state <= DONE;

        DONE:
          state <= IDLE;
      endcase
    end
  end

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      data  <= 4'b0;
      done  <= 0;
    end else begin
      case (state)
        IDLE:
          data  <= 4'b0;
          done  <= 0;

        TAP1:
          data  <= {in, 3'b0};
          done  <= 0;

        TAP2:
          data  <= {in, data[3:1]};
          done  <= 0;

        TAP3:
          data  <= {in, data[3:2]};
          done  <= 0;

        DONE:
          data  <= {in, data[3:2]};
          done  <= 1;
      endcase
    end
  end

endmodule
