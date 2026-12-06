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
    # feed back Test 1's output results (cycles 1..7) through y_prev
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