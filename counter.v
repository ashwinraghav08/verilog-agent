module four_bit_counter (
    input  wire clk,
    input  wire rst,
    output reg [3:0] q_out
);

    always @(posedge clk) begin
        if (rst)
            q_out <= 4'd0;
        else
            q_out <= q_out + 1;
    end

endmodule
