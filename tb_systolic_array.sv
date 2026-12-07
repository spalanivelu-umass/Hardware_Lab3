`timescale 1ns/1ps

module tb_systolic_array;

  logic clk;
  logic rst_n;
  logic signed [7:0] x_in;
  logic signed [7:0] y_prev;
  logic signed [7:0] w1, w2, w3;
  logic signed [7:0] y_result;

  logic signed [7:0] xs [0:15];
  logic signed [7:0] ps [0:15];
  integer i;

  systolic_array_top dut (
    .clk(clk),
    .rst_n(rst_n),
    .x_in(x_in),
    .y_prev(y_prev),
    .w1(w1),
    .w2(w2),
    .w3(w3),
    .y_result(y_result)
  );

  initial clk = 0;
  always #5 clk = ~clk;

  task clear;
    for (i = 0; i < 16; i = i + 1) begin
      xs[i] = 0;
      ps[i] = 0;
    end
  endtask

  task run(input integer n);
    rst_n = 0;
    @(posedge clk); #1;
    rst_n = 1;
    for (i = 0; i < n; i = i + 1) begin
      x_in   = xs[i];
      y_prev = ps[i];
      @(posedge clk); #1;
      $display("cycle %0d  x=%0d  yprev=%0d  y=%0d", i, x_in, y_prev, y_result);
    end
  endtask

  initial begin
    x_in = 0;
    y_prev = 0;
    w1 = 2; w2 = 3; w3 = 4;

    $display("Test 1");
    clear;
    xs[0] = 5; xs[1] = 6; xs[2] = 7;
    run(10);

    $display("Test 2");
    clear;
    xs[0] = 5;  xs[1] = 6;  xs[2] = 7;
    ps[0] = 20; ps[1] = 24; ps[2] = 43; ps[3] = 18;
    ps[4] = 31; ps[5] = 12; ps[6] = 14;
    run(10);

    $display("Test 3");
    clear;
    xs[0] = 1; xs[2] = 2; xs[4] = 3; xs[6] = 4;
    xs[1] = 5; xs[3] = 6; xs[5] = 7; xs[7] = 8;
    run(14);

    $display("Test 4");
    clear;
    w1 = -2; w2 = 3; w3 = -4;
    xs[0] = -5; xs[1] = 6;  xs[2] = -7;
    ps[0] = 3;  ps[1] = -7; ps[2] = 1;
    run(10);

    $display("Done");
    $finish;
  end

endmodule
