module counter_en (
    input  wire clk,
    input  wire rst,
    input  wire en,
    output reg  [3:0] q
);

    always @(posedge clk) begin
        if (rst)
            q <= 4'd0;
        else
            q <= q + 1'b1;   // BUG: ignores en, counts every edge
    end

endmodule
