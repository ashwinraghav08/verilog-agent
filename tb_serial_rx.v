`timescale 1ns/1ps
module tb;
  reg clk = 0, rst_n = 0, start = 0, in = 0;
  wire [3:0] data;
  wire done;
  integer i, v, checks = 0, errors = 0;

  serial_rx dut (.clk(clk), .rst_n(rst_n), .start(start), .in(in),
                 .data(data), .done(done));
  always #5 clk = ~clk;

  task check(input exp_done, input [3:0] exp_data, input check_data);
    begin
      checks = checks + 1;
      if (done !== exp_done || (check_data && data !== exp_data)) begin
        errors = errors + 1;
        if (check_data)
          $display("MISMATCH at %0t: expected done=%b data=%b, got done=%b data=%b",
                   $time, exp_done, exp_data, done, data);
        else
          $display("MISMATCH at %0t: still receiving %b, expected done=%b, got done=%b",
                   $time, exp_data, exp_done, done);
      end
    end
  endtask

  task send(input [3:0] value);
    begin
      @(negedge clk) start = 1;
      @(negedge clk) start = 0;
      for (i = 3; i >= 0; i = i - 1) begin
        in = value[i];
        check(0, value, 0);
        @(negedge clk);
      end
      check(1, value, 1);
      in = ~in;
      @(negedge clk) check(0, value, 1);
      @(negedge clk) check(0, value, 1);
    end
  endtask

  initial begin
    @(negedge clk);
    @(negedge clk) rst_n = 1;
    for (v = 0; v < 16; v = v + 1) send(v[3:0]);
    if (errors == 0) $display("PASS - %0d checks, 0 errors", checks);
    else             $display("FAIL - %0d errors in %0d checks", errors, checks);
    $finish;
  end
endmodule
