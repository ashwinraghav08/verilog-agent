module seq101 (
  input  wire clk,
  input  wire rst_n,
  input  wire in,
  output wire found
);

  // We need to store the last 3 bits sampled from 'in'.
  // Let history[2] be the bit from 2 cycles ago.
  // Let history[1] be the bit from 1 cycle ago.
  // Let history[0] be the current bit (just sampled).
  reg [2:0] history;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      // Synchronous reset: clear history on next rising edge
      history <= 3'b000;
    end else begin
      // Shift left: move bit from 1 cycle ago to 2 cycles ago position,
      // and current bit to 1 cycle ago position.
      // Actually, simpler logic for a shift register of length 3:
      // New history = {history[1], history[0], in}
      // This means:
      // hist_new[2] = hist_old[1] (bit from t-1)
      // hist_new[1] = hist_old[0] (bit from t-2)
      // hist_new[0] = in       (bit from t)
      
      history <= {history[1], history[0], in};
    end
  end

  // Check if the pattern 101 is present in the last 3 bits.
  // history[2]=1, history[1]=0, history[0]=1
  assign found = (history == 3'b101);

endmodule
