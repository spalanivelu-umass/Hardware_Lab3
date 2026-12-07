# Lab 3 - 3-Tap Systolic Array (W1 Cascade)

This lab builds a 3-slice systolic array in SystemVerilog. X samples move one way through the array and the partial sums (Y) move the other way. Each slice holds one fixed weight. I simulated it in Vivado XSim, synthesized and implemented it, and checked the results with a Python model.

## Files

- `systolic_slice.sv` - one processing element (PE)
- `systolic_array_top.sv` - top level with 3 slices
- `tb_systolic_array.sv` - testbench
- `python.py` - Python reference model

---

## Part (a) - Unit slice (PE)

Each slice does one signed multiply-accumulate per clock:

    y_out = y_in + x * w

It has an X flip-flop, a multiplier, a latch on the product, an adder and a Y output flip-flop. All signals are signed, so negative numbers work. The product is 16 bits but I keep the lower 8 bits.

The latch is there to stop a hold-time problem. On the rising edge x_reg changes, and without the latch the new product could reach the Y flip-flop while it is still capturing the old sum. The latch is open when clk is low and closes on the rising edge, so the adder still sees the old product during the edge. The trade-off is that the multiplier only has half a clock period to settle.

```systemverilog
module systolic_slice #(
    parameter DATA_WIDTH = 8
) (
    input  logic                         clk,
    input  logic                         rst_n,
    input  logic signed [DATA_WIDTH-1:0] x_in,
    input  logic signed [DATA_WIDTH-1:0] w_in,
    input  logic signed [DATA_WIDTH-1:0] y_in,
    output logic signed [DATA_WIDTH-1:0] x_out,
    output logic signed [DATA_WIDTH-1:0] y_out
);

    logic signed [DATA_WIDTH-1:0]   x_reg;
    logic signed [2*DATA_WIDTH-1:0] product;
    logic signed [DATA_WIDTH-1:0]   prod_lat;

    assign product = x_reg * w_in;
    assign x_out   = x_reg;

    always_latch begin
        if (!rst_n)
            prod_lat = 0;
        else if (!clk)
            prod_lat = product[DATA_WIDTH-1:0];
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            x_reg <= 0;
            y_out <= 0;
        end else begin
            x_reg <= x_in;
            y_out <= y_in + prod_lat;
        end
    end

endmodule
```

---

## Part (b) - Top-level array

Three slices are connected in a chain. X enters at slice 3 and the output from slice 1 is not used. Y enters at slice 1 from `y_prev` and comes out of slice 3 as `y_result`. Weights w1, w2 and w3 stay in slices 1, 2 and 3.

```systemverilog
module systolic_array_top #(
    parameter DATA_WIDTH = 8
) (
    input  logic                         clk,
    input  logic                         rst_n,
    input  logic signed [DATA_WIDTH-1:0] x_in,
    input  logic signed [DATA_WIDTH-1:0] y_prev,
    input  logic signed [DATA_WIDTH-1:0] w1,
    input  logic signed [DATA_WIDTH-1:0] w2,
    input  logic signed [DATA_WIDTH-1:0] w3,
    output logic signed [DATA_WIDTH-1:0] y_result
);

    logic signed [DATA_WIDTH-1:0] x1, x2, x_ignored;
    logic signed [DATA_WIDTH-1:0] y1, y2;

    systolic_slice #(DATA_WIDTH) slice3 (
        .clk(clk), .rst_n(rst_n),
        .x_in(x_in), .w_in(w3), .y_in(y2),
        .x_out(x2), .y_out(y_result)
    );

    systolic_slice #(DATA_WIDTH) slice2 (
        .clk(clk), .rst_n(rst_n),
        .x_in(x2), .w_in(w2), .y_in(y1),
        .x_out(x1), .y_out(y2)
    );

    systolic_slice #(DATA_WIDTH) slice1 (
        .clk(clk), .rst_n(rst_n),
        .x_in(x1), .w_in(w1), .y_in(y_prev),
        .x_out(x_ignored), .y_out(y1)
    );

endmodule
```

Following the registers through gives the output at cycle k:

    y(k) = w3*x(k-1) + w2*x(k-3) + w1*x(k-5) + y_prev(k-2)

The X indices are 2 apart because X and Y move toward each other. The first output comes out one clock after x(0) goes in, and it takes 5 clocks to get a full 3-tap result.

---
### Waveforms

**Test 1 - y_prev = 0**

![Test 1 waveform](images/test1_waveform.png)

**Test 2 - Feedback**

![Test 2 waveform](images/test2_waveform.png)

**Test 3 - Interleaved**

![Test 3 waveform](images/test3_waveform.png)

**Test 4 - Negative values**

![Test 4 waveform](images/test4_waveform.png)
## Part (c) - Testbench

The testbench resets the array before each test, sends in one x_in and one y_prev value every clock, and prints y_result just after each rising edge. Tests 1 to 3 are the ones the lab asks for. Test 4 is an extra one with negative numbers.

```systemverilog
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
        .clk(clk), .rst_n(rst_n), .x_in(x_in), .y_prev(y_prev),
        .w1(w1), .w2(w2), .w3(w3), .y_result(y_result)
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
```

### Simulation output (Vivado Tcl console)

```
Test 1
cycle 0  x=5  yprev=0  y=0
cycle 1  x=6  yprev=0  y=20
cycle 2  x=7  yprev=0  y=24
cycle 3  x=0  yprev=0  y=43
cycle 4  x=0  yprev=0  y=18
cycle 5  x=0  yprev=0  y=31
cycle 6  x=0  yprev=0  y=12
cycle 7  x=0  yprev=0  y=14
cycle 8  x=0  yprev=0  y=0
cycle 9  x=0  yprev=0  y=0
Test 2
cycle 0  x=5  yprev=20  y=0
cycle 1  x=6  yprev=24  y=20
cycle 2  x=7  yprev=43  y=44
cycle 3  x=0  yprev=18  y=67
cycle 4  x=0  yprev=31  y=61
cycle 5  x=0  yprev=12  y=49
cycle 6  x=0  yprev=14  y=43
cycle 7  x=0  yprev=0  y=26
cycle 8  x=0  yprev=0  y=14
cycle 9  x=0  yprev=0  y=0
Test 3
cycle 0  x=1  yprev=0  y=0
cycle 1  x=5  yprev=0  y=4
cycle 2  x=2  yprev=0  y=20
cycle 3  x=6  yprev=0  y=11
cycle 4  x=3  yprev=0  y=39
cycle 5  x=7  yprev=0  y=20
cycle 6  x=4  yprev=0  y=56
cycle 7  x=8  yprev=0  y=29
cycle 8  x=0  yprev=0  y=65
cycle 9  x=0  yprev=0  y=18
cycle 10  x=0  yprev=0  y=38
cycle 11  x=0  yprev=0  y=8
cycle 12  x=0  yprev=0  y=16
cycle 13  x=0  yprev=0  y=0
Test 4
cycle 0  x=-5  yprev=3  y=0
cycle 1  x=6  yprev=-7  y=20
cycle 2  x=-7  yprev=1  y=-21
cycle 3  x=0  yprev=0  y=6
cycle 4  x=0  yprev=0  y=19
cycle 5  x=0  yprev=0  y=-11
cycle 6  x=0  yprev=0  y=-12
cycle 7  x=0  yprev=0  y=14
cycle 8  x=0  yprev=0  y=0
cycle 9  x=0  yprev=0  y=0
Done
```

---

## Part (d) - Python reference model

The Python model copies every pipeline register in the hardware. Each cycle it also compares its result with the equation from Part (b) and prints `MISMATCH` if they don't agree. It matched the Vivado output on all 44 cycles.

```python
def wrap(v, bits=8):
    v = v & ((1 << bits) - 1)
    if v >= 1 << (bits - 1):
        v -= 1 << bits
    return v


class SystolicArray:
    def __init__(self, w1, w2, w3, bits=8):
        self.w1, self.w2, self.w3 = w1, w2, w3
        self.bits = bits
        self.reset()

    def reset(self):
        self.xr1 = self.xr2 = self.xr3 = 0
        self.y1 = self.y2 = self.y3 = 0

    def step(self, x_in, y_prev):
        b = self.bits
        n_y1 = wrap(y_prev + self.xr1 * self.w1, b)
        n_y2 = wrap(self.y1 + self.xr2 * self.w2, b)
        n_y3 = wrap(self.y2 + self.xr3 * self.w3, b)
        self.xr1, self.xr2, self.xr3 = self.xr2, self.xr3, wrap(x_in, b)
        self.y1, self.y2, self.y3 = n_y1, n_y2, n_y3
        return self.y3


def dot_product(xs, ps, w, k, bits=8):
    def gx(i):
        return xs[i] if 0 <= i < len(xs) else 0

    def gp(i):
        return ps[i] if 0 <= i < len(ps) else 0

    total = w[2] * gx(k - 1) + w[1] * gx(k - 3) + w[0] * gx(k - 5) + gp(k - 2)
    return wrap(total, bits)


def run(name, w, xs, ps, cycles):
    xs = xs + [0] * (cycles - len(xs))
    ps = ps + [0] * (cycles - len(ps))
    dut = SystolicArray(*w)
    print(name)
    out = []
    for k in range(cycles):
        y = dut.step(xs[k], ps[k])
        ref = dot_product(xs, ps, w, k)
        flag = "" if y == ref else "  MISMATCH"
        print(f"cycle {k}  x={xs[k]}  yprev={ps[k]}  y={y}{flag}")
        out.append(y)
    return out


def interleave(a, b):
    xs = []
    for i in range(max(len(a), len(b))):
        xs.append(a[i] if i < len(a) else 0)
        xs.append(b[i] if i < len(b) else 0)
    return xs


def fir(stream, w, k):
    def g(i):
        return stream[i] if 0 <= i < len(stream) else 0
    return wrap(w[2] * g(k) + w[1] * g(k - 1) + w[0] * g(k - 2))


if __name__ == "__main__":
    w = (2, 3, 4)
    out1 = run("Test 1", w, [5, 6, 7], [], 10)
    run("Test 2", w, [5, 6, 7], out1[1:8], 10)

    a = [1, 2, 3, 4]
    b = [5, 6, 7, 8]
    out = run("Test 3", w, interleave(a, b), [], 14)
    ok = True
    for m in range(len(a)):
        if out[2 * m + 1] != fir(a, w, m):
            ok = False
    for m in range(1, len(b) + 1):
        if out[2 * m] != fir(b, w, m - 1):
            ok = False
    print("interleave check:", "ok" if ok else "FAILED")

    run("Test 4", (-2, 3, -4), [-5, 6, -7], [3, -7, 1], 10)
```

Run it with:

    python python.py

The output is the same as the Vivado output above, with one extra line after Test 3:

```
interleave check: ok
```

The RTL cuts the product down to 8 bits before the add, and Python wraps after the add. With 8-bit wraparound both give the same answer, which the matching outputs show.

---

## Synthesis and implementation

### Constraints

```tcl
create_clock -period 12.000 -name clk [get_ports clk]

set_input_delay  -clock clk 1.000 [get_ports {rst_n x_in[*] y_prev[*] w1[*] w2[*] w3[*]}]
set_output_delay -clock clk 1.000 [get_ports {y_result[*]}]
```
![Schematic](images/schematic.png)

### Utilization

| Resource | Used | Available |
|----------|------|-----------|
| Slice LUTs | 127 | 8,000 |
| Slice registers | 72 | 16,000 |
| Slices | 45 | 3,650 |
| Bonded IOB | 50 | 150 |
| BUFGCTRL | 1 | 32 |
| DSP | 0 | - |

The 72 registers are 3 slices x (8 X + 8 Y + 8 latch bits). Vivado counts latch bits as registers, which shows the latch was really built in hardware. No DSP blocks were used. Only the lower 8 bits of each product are kept, so small LUT multipliers worked out cheaper.

### Timing

| Run | Clock | Setup WNS | Hold WHS | Result |
|-----|-------|-----------|----------|--------|
| Synthesized | 10 ns | +0.166 ns | -0.116 ns | hold estimate fails |
| Implemented | 10 ns | -0.280 ns | +0.076 ns | setup fails |
| Synthesized | 12 ns | +1.166 ns | -0.116 ns | hold estimate fails |
| Implemented | 12 ns | +0.406 ns | +0.050 ns | all constraints met |

The hold failures after synthesis are only estimates made before routing. The router fixed them in both implementation runs. At 10 ns the worst setup path was rise to fall: from the X register through the multiplier into the latch, which only gets the low half of the clock. At 12 ns all constraints are met, which gives an estimated Fmax of 1000 / (12 - 0.406) = about 86 MHz.

This is the trade-off from Part (a): the latch fixes the hold problem at the Y flip-flop, but the multiplier only gets half a cycle for setup.
