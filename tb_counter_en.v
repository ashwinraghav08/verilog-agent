`timescale 1ns/1ps

module tb_counter_en;

    reg clk = 0;
    reg rst = 1;
    reg en  = 0;
    wire [3:0] q;

    reg [3:0] expected = 0;
    integer errors = 0;
    integer checks  = 0;

    counter_en dut (.clk(clk), .rst(rst), .en(en), .q(q));

    always #5 clk = ~clk;

    always @(posedge clk) begin
        #1;
        if (rst)        expected = 4'd0;
        else if (en)    expected = expected + 1'b1;
        // else: hold, same as the design

        checks = checks + 1;
        if (q !== expected) begin
            $display("MISMATCH at %0t: en=%b expected %0d, got %0d",
                     $time, en, expected, q);
            errors = errors + 1;
        end
    end

    initial begin
        $dumpfile("counter_en.vcd");
        $dumpvars(0, tb_counter_en);

        #22 rst = 0;
             en  = 1;   // count
        #50  en  = 0;   // freeze
        #50  en  = 1;   // resume
        #50  en  = 0;   // freeze again
        #30  en  = 1;
        #60;

        if (errors == 0) $display("PASS - %0d checks, 0 errors", checks);
        else             $display("FAIL - %0d errors in %0d checks", errors, checks);
        $finish;
    end

endmodule
