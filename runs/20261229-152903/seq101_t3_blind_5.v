module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  reg [2:0] state;
  parameter IDLE = 3'd0;
  parameter S1   = 3'd1; // Saw '1'
  parameter S2   = 3'd2; // Saw '1', '0'

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= IDLE;
    else case (state)
      IDLE: 
        if (in == 1'b1)
          state <= S1;
        else
          state <= IDLE;

      S1: 
        if (in == 1'b0)
          state <= S2;
        else
          state <= S1;

      S2: 
        if (in == 1'b1)
          state <= IDLE; // Match found! Reset to start for overlapping
        else
          state <= S1;

      default:
        state <= IDLE;
    endcase
  end

  assign found = (state == S2 && in == 1'b1);

endmodule
