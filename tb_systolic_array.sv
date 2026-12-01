module tb_systolic_array;

    parameter DATA_WIDTH = 8;

    reg clk = 0;
    reg rst_n;
    reg signed [DATA_WIDTH-1:0] x_in, y_prev;
    reg signed [DATA_WIDTH-1:0] w1, w2, w3;
    wire signed [DATA_WIDTH-1:0] y_result;

    reg signed [DATA_WIDTH-1:0] xs [0:31];
    reg signed [DATA_WIDTH-1:0] ps [0:31];
    reg signed [DATA_WIDTH-1:0] e;
    integer k, errors;

    systolic_array_top #(.DATA_WIDTH(DATA_WIDTH)) dut (
        .clk(clk), .rst_n(rst_n), .x_in(x_in), .y_prev(y_prev),
        .w1(w1), .w2(w2), .w3(w3), .y_result(y_result)
    );

    always #5 clk = ~clk;

    function signed [DATA_WIDTH-1:0] getx(input integer i);
        getx = (i < 0) ? 0 : xs[i];
    endfunction

    function signed [DATA_WIDTH-1:0] getp(input integer i);
        getp = (i < 0) ? 0 : ps[i];
    endfunction

    task clear;
        integer i;
        begin
            for (i = 0; i < 32; i = i + 1) begin
                xs[i] = 0;
                ps[i] = 0;
            end
        end
    endtask

    task run(input integer n);
        begin
            @(negedge clk);
            rst_n = 0;
            @(negedge clk);
            rst_n = 1;
            for (k = 0; k < n; k = k + 1) begin
                @(negedge clk);
                x_in = xs[k];
                y_prev = ps[k];
                @(posedge clk);
                #1;
                e = w3*getx(k-1) + w2*getx(k-3) + w1*getx(k-5) + getp(k-2);
                if (y_result !== e) begin
                    errors = errors + 1;
                    $display("cycle %0d  x=%0d  yprev=%0d  y=%0d  expected=%0d  FAIL", k, x_in, y_prev, y_result, e);
                end else
                    $display("cycle %0d  x=%0d  yprev=%0d  y=%0d", k, x_in, y_prev, y_result);
            end
        end
    endtask

    initial begin
        $dumpfile("systolic_array.vcd");
        $dumpvars(0, tb_systolic_array);
        errors = 0;
        x_in = 0;
        y_prev = 0;
        w1 = 2;
        w2 = 3;
        w3 = 4;

        $display("Test 1");
        clear;
        xs[0] = 5; xs[1] = 6; xs[2] = 7;
        run(10);

        $display("Test 2");
        clear;
        xs[0] = 5; xs[1] = 6; xs[2] = 7;
        ps[0] = 10; ps[1] = 20; ps[2] = 30;
        run(10);

        $display("Test 3");
        clear;
        xs[0] = 2;  xs[2] = 3;  xs[4] = 4;  xs[6] = 5;
        xs[1] = 10; xs[3] = 20; xs[5] = 30; xs[7] = 40;
        run(14);

        $display("Test 4");
        clear;
        w1 = -2; w2 = 3; w3 = -4;
        xs[0] = -5; xs[1] = 6; xs[2] = -7;
        ps[0] = 3;  ps[1] = -7; ps[2] = 1;
        run(10);
        
        $finish;
    end

endmodule
