# 3-Tap Systolic Array (W1 Cascade) - Lab 3

SystemVerilog implementation of a 3-slice systolic array for a hardware for machine learning course. X samples and partial sums (Y) move through the array in opposite directions, and each slice holds one fixed weight. Tested in Vivado XSim and checked against a Python model.

## Files

| File | What it is |
|------|------------|
| `systolic_slice.sv` | One processing element (PE): y_out = y_in + x * w |
| `systolic_array_top.sv` | Top level, three slices chained together |
| `tb_systolic_array.sv` | Testbench with 4 test cases |
| `python.py` | Cycle-accurate Python reference model |

## How it works

Each slice has an X register, a multiplier, a latch on the product, an adder and a Y output register. All arithmetic is signed 8-bit (two's complement). The product is 16 bits wide but only the lower 8 bits are kept.

X enters at slice 3 and moves toward slice 1. Y enters at slice 1 (from `y_prev`) and leaves slice 3 as `y_result`. Since the two streams move toward each other, each weight sees every second X sample. This means back-to-back outputs belong to two interleaved computations.

The output at cycle k is:

    y(k) = w3*x(k-1) + w2*x(k-3) + w1*x(k-5) + y_prev(k-2)

### Why the latch is there

With data moving both ways there is a hold-time risk: when x_reg changes on the clock edge, the new product could get through the adder before the Y register finishes capturing the old sum. The latch is transparent while clk is low and closes on the rising edge, so the adder keeps seeing the old product during the edge. The downside is that the multiplier only gets the low half of the clock period to settle.

## Tests

Weights are w1 = 2, w2 = 3, w3 = 4 unless noted.

| Test | Input | Output (from cycle 0) |
|------|-------|------------------------|
| 1. y_prev = 0 | x = 5, 6, 7 | 0, 20, 24, 43, 18, 31, 12, 14, 0, 0 |
| 2. Feedback | x = 5, 6, 7, y_prev = test 1 outputs | 0, 20, 44, 67, 61, 49, 43, 26, 14, 0 |
| 3. Interleaved | 1,2,3,4 on even cycles, 5,6,7,8 on odd | 0, 4, 20, 11, 39, 20, 56, 29, 65, 18, 38, 8, 16, 0 |
| 4. Negative | w = -2, 3, -4, x = -5, 6, -7, y_prev = 3, -7, 1 | 0, 20, -21, 6, 19, -11, -12, 14, 0, 0 |

The Python model matches the XSim output on all 44 cycles.

## Running it

**Vivado:** add the three `.sv` files, set `tb_systolic_array` as the simulation top and run behavioral simulation. The results print in the Tcl console.

**Python:**

    python python.py

Each line gets flagged `MISMATCH` if the model and the closed-form equation disagree. Test 3 also prints an interleave check at the end.

## Synthesis results

Clock constraint: 12 ns (83.3 MHz)

| Resource | Used |
|----------|------|
| LUTs | 127 |
| Registers | 72 (includes 24 latch bits) |
| IOB | 50 |
| DSP | 0 |

| Run | Clock | Setup WNS | Hold WHS |
|-----|-------|-----------|----------|
| Implemented | 10 ns | -0.280 ns (fails) | +0.076 ns |
| Implemented | 12 ns | +0.406 ns | +0.050 ns |

At 10 ns setup timing fails. The worst path is rise-to-fall, going from the X register through the multiplier into the latch, which only has half a cycle. At 12 ns all constraints are met. Estimated Fmax is about 86 MHz.

The multipliers were built from LUTs instead of DSP blocks, because only the lower 8 bits of each product are kept.
