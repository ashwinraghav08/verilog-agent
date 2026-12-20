module shift_register (
    input  wire clk,
    input  wire rst,
    input  wire serial_in,
    output reg  [3:0] q
);

    always @(posedge clk) begin
        if (rst) begin
            q <= 4'b0000;
        end else begin
            q[0] = serial_in;
            q[1] = q[0];
            q[2] = q[1];
            q[3] = q[2];
        end
    end

endmodule
