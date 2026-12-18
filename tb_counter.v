`timescale 1ns/1ps

module tb_counter;

    reg clk = 0;
    reg rst = 1;
    wire [3:0] q_out;

    reg [3:0] expected = 0;
    integer errors = 0;
    integer checks = 0;

    four_bit_counter dut (
        .clk(clk),
        .rst(rst),
        .q_out(q_out)
    );

    always #5 clk = ~clk;

    always @(posedge clk) begin
        #1;
        if (rst) expected = 4'd0;
        else     expected = expected + 1'b1;

        checks = checks + 1;

        if (q_out !== expected) begin
            $display("MISMATCH at time %0t: expected %0d, got %0d", $time, expected, q_out);
            errors = errors + 1;
        end
    end

    initial begin
        $dumpfile("counter.vcd");
        $dumpvars(0, tb_counter);

        #22 rst = 0;
        #250;

        if (errors == 0)
            $display("PASS - %0d checks, 0 errors", checks);
        else
            $display("FAIL - %0d errors in %0d checks", errors, checks);

        $finish;
    end

endmodule
