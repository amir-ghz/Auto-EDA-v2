#!/usr/bin/env python3
"""Golden model for Eyeriss-45 (spec: stages/01_spec/output/spec.md).

Pure-integer Python. Provides
  conv_ref      direct convolution with the spec section 2 arithmetic (the oracle)
  rlc_encode/rlc_decode   spec section 3 format
  map_layer     spec section 4.8 mapping: register writes, ID tables, word streams,
                expected output words, expected zero-gated MAC cycles
and writers for every testbench's vector files (see `main`).
"""
import argparse
import os
import random

ROWS, COLS = 12, 14
GLB_VALUES = 27 * 2048          # 27 banks x 512 words x 4 values
BANK_VALUES = 2048
MASK16 = 0xFFFF


def s16(v):
    v &= MASK16
    return v - 0x10000 if v & 0x8000 else v


def p16(a, w, sh):
    """Product of two signed 16-bit values, arithmetic shift, truncate to 16 bits."""
    return ((s16(a) * s16(w)) >> sh) & MASK16


def conv_ref(I, Wt, C, M, H, W, R, S, U, sh):
    """I[c][y][x], Wt[m][c][r][s] -> O[m][e][f] (16-bit, unsigned representation)."""
    E = (H - R) // U + 1
    F = (W - S) // U + 1
    O = [[[0] * F for _ in range(E)] for _ in range(M)]
    for m in range(M):
        for e in range(E):
            for f in range(F):
                acc = 0
                for c in range(C):
                    for r in range(R):
                        row = I[c][e * U + r]
                        wr = Wt[m][c][r]
                        for s in range(S):
                            acc += p16(row[f * U + s], wr[s], sh)
                O[m][e][f] = acc & MASK16
    return O


def relu(v):
    return 0 if s16(v) < 0 else v & MASK16


# ---------------------------------------------------------------- RLC
def rlc_pairs(vals):
    pairs, run = [], 0
    n = len(vals)
    for i, v in enumerate(vals):
        v &= MASK16
        last = i == n - 1
        if v == 0 and run < 31 and not last:
            run += 1
        else:
            pairs.append((run, v))
            run = 0
    return pairs


def rlc_encode(vals):
    pairs = rlc_pairs(vals)
    words = []
    for i in range(0, len(pairs), 3):
        grp = pairs[i:i + 3]
        w = 0
        for k, (run, lvl) in enumerate(grp):
            w |= ((run & 31) | (lvl << 5)) << (21 * k)
        if i + 3 >= len(pairs):
            w |= 1 << 63
        words.append(w)
    return words


def rlc_decode(words, n):
    out = []
    for w in words:
        for k in range(3):
            pr = (w >> (21 * k)) & ((1 << 21) - 1)
            run, lvl = pr & 31, pr >> 5
            for _ in range(run):
                if len(out) < n:
                    out.append(0)
            if len(out) < n:
                out.append(lvl)
        if len(out) >= n:
            break
    assert len(out) == n
    return out


# ---------------------------------------------------------------- mapping
def rand_val(rng, zero_frac, bits=16, lo=None, hi=None):
    if rng.random() < zero_frac:
        return 0
    if lo is None:
        v = rng.randrange(-(1 << (bits - 1)), 1 << (bits - 1))
    else:
        v = rng.randrange(lo, hi + 1)
    if v == 0:
        v = 1
    return v & MASK16


def pack4(vals):
    words = []
    for i in range(0, len(vals), 4):
        w = 0
        for k, v in enumerate(vals[i:i + 4]):
            w |= (v & MASK16) << (16 * k)
        words.append(w)
    return words


def map_layer(L, seed):
    """L: dict with C M H W R S U t q p Et SH RELU zf (ifmap zero fraction) wzf, amp."""
    rng = random.Random(seed)
    C, M, H, W, R, S, U = (L[k] for k in "C M H W R S U".split())
    t, q, p, Et, sh, rl = L["t"], L["q"], L["p"], L["Et"], L["SH"], L["RELU"]
    E = (H - R) // U + 1
    F = (W - S) // U + 1
    SQ, UQ, NF = S * q, U * q, S * q * p
    ROWS_ACT, NY, WU = t * R, R + (Et - 1) * U, (F - 1) * U + S
    assert SQ <= 12 and p <= 24 and NF <= 224 and ROWS_ACT <= ROWS and Et <= COLS
    assert U <= S and NY <= 63 and C % (t * q) == 0 and M % p == 0 and E % Et == 0
    NET, NMG, NCG = E // Et, M // p, C // (t * q)
    amp = L.get("amp", 1 << 15)
    I = [[[rand_val(rng, L["zf"], lo=-amp, hi=amp - 1) for _ in range(W)] for _ in range(H)]
         for _ in range(C)]
    Wt = [[[[rand_val(rng, L.get("wzf", 0.05), lo=-amp, hi=amp - 1) for _ in range(S)]
            for _ in range(R)] for _ in range(C)] for _ in range(M)]
    O = conv_ref(I, Wt, C, M, H, W, R, S, U, sh)
    IFM_BASE = 0
    nI = C * H * W
    PS_BASE = -(-nI // BANK_VALUES) * BANK_VALUES
    N_OUT = M * E * F
    assert PS_BASE + N_OUT <= GLB_VALUES, "layer does not fit the GLB"

    regs = [
        (0x001, nI), (0x002, IFM_BASE), (0x003, PS_BASE), (0x004, N_OUT),
        (0x005, SQ | (UQ << 4) | (p << 8) | (NF << 13)),
        (0x006, F | (sh << 10) | (rl << 14)),
        (0x007, ROWS_ACT | (Et << 4) | (t << 8) | (q << 12)),
        (0x008, NY | (WU << 6)),
        (0x009, NET | (NMG << 8) | (NCG << 16)),
        (0x00A, W), (0x00B, H * W), (0x00C, t * q * H * W), (0x00D, Et * U * W),
        (0x00E, E * F), (0x00F, p * E * F), (0x010, Et * F), (0x011, ROWS_ACT * NF),
        (0x012, q * H * W),
    ]
    # ID tables: g = 0 filter, 1 ifmap, 2 psum
    for r in range(ROWS):
        act = r < ROWS_ACT
        regs.append((0x200 + 16 * 0 + r, r if act else 15))
        regs.append((0x200 + 16 * 1 + r, (r // R) if act else 15))
        regs.append((0x200 + 16 * 2 + r, r if act else 15))
        for j in range(COLS):
            i = r * COLS + j
            colact = act and j < Et
            regs.append((0x400 + 256 * 0 + i, 0 if colact else 63))
            regs.append((0x400 + 256 * 1 + i, ((r % R) + j * U) if colact else 63))
            regs.append((0x400 + 256 * 2 + i, j if colact else 63))

    flat_I = [I[c][y][x] for c in range(C) for y in range(H) for x in range(W)]
    load_words = rlc_encode(flat_I)
    assert rlc_decode(load_words, nI) == flat_I

    run_words, gated, macs = [], 0, 0
    for et in range(NET):
        for mg in range(NMG):
            for cg in range(NCG):
                fv = []
                for r in range(ROWS_ACT):
                    k, i = divmod(r, R)
                    for s in range(S):
                        for cq in range(q):
                            c = cg * t * q + k * q + cq
                            for m in range(p):
                                fv.append(Wt[mg * p + m][c][i][s])
                run_words += pack4(fv)
                for r in range(ROWS_ACT):
                    k, i = divmod(r, R)
                    for j in range(Et):
                        y = (et * Et + j) * U + i
                        for x in range(F):
                            for s in range(S):
                                for cq in range(q):
                                    c = cg * t * q + k * q + cq
                                    macs += p
                                    if I[c][y][x * U + s] == 0:
                                        gated += p
    flat_O = [O[m][e][f] for m in range(M) for e in range(E) for f in range(F)]
    out_vals = [relu(v) if rl else v for v in flat_O]
    out_words = rlc_encode(out_vals)
    info = dict(E=E, F=F, NET=NET, NMG=NMG, NCG=NCG, passes=NET * NMG * NCG,
                ROWS_ACT=ROWS_ACT, Et=Et, PS_BASE=PS_BASE, N_OUT=N_OUT, nI=nI,
                macs=macs, gated=gated,
                ifmap_zero_frac=sum(1 for v in flat_I if v == 0) / nI,
                out_zero_frac=sum(1 for v in out_vals if v == 0) / N_OUT)
    return dict(regs=regs, load=load_words, run=run_words, out=out_words,
                psum=flat_O, info=info)


# ---------------------------------------------------------------- writers
def wr(path, lines):
    with open(path, "w") as f:
        f.write("\n".join(lines) + "\n")


def gen_top(outdir, name, L, seed):
    d = map_layer(L, seed)
    os.makedirs(outdir, exist_ok=True)
    b = os.path.join(outdir, name)
    wr(b + "_cfg.hex", ["%03x%08x" % (a, v) for a, v in d["regs"]])
    wr(b + "_load.hex", ["%016x" % w for w in d["load"]])
    wr(b + "_run.hex", ["%016x" % w for w in d["run"]])
    wr(b + "_out.hex", ["%016x" % w for w in d["out"]])
    wr(b + "_psum.hex", ["%04x" % v for v in d["psum"]])
    i = d["info"]
    args = ("+NCFG=%d +NLOAD=%d +NRUN=%d +NOUT=%d +NPSUM=%d +PSBASE=%d +GATED=%d +MACS=%d"
            % (len(d["regs"]), len(d["load"]), len(d["run"]), len(d["out"]), i["N_OUT"],
               i["PS_BASE"], i["gated"], i["macs"]))
    wr(b + ".args", [args])
    wr(b + "_info.txt", ["%s=%s" % kv for kv in sorted(i.items())] + ["layer=%r" % (L,)])
    return d


def gen_rlc(outdir, seed, nstreams=60):
    rng = random.Random(seed)
    vals, words, hdr = [], [], []
    for n in range(nstreams):
        ln = rng.choice([1, 2, 3, 5, 31, 32, 33, 64, 100, 257])
        zf = rng.choice([0.0, 0.3, 0.6, 0.9, 0.99, 1.0])
        v = [rand_val(rng, zf) for _ in range(ln)]
        w = rlc_encode(v)
        assert rlc_decode(w, ln) == v
        hdr.append("%08x%08x" % (ln, len(w)))
        vals += ["%04x" % x for x in v]
        words += ["%016x" % x for x in w]
    wr(os.path.join(outdir, "rlc_hdr.hex"), hdr)
    wr(os.path.join(outdir, "rlc_vals.hex"), vals)
    wr(os.path.join(outdir, "rlc_words.hex"), words)
    wr(os.path.join(outdir, "rlc.args"), ["+NSTREAM=%d +NVALS=%d +NWORDS=%d" %
                                          (nstreams, len(vals), len(words))])


def pe_model(cfg, filt, ifm, pin):
    """One PE pass: returns psum_out list and gated MAC count."""
    S, q, p, U, F, sh = cfg
    SQ, UQ = S * q, U * q
    out, gated = [], 0
    for x in range(F):
        win = ifm[x * UQ: x * UQ + SQ]
        acc = [0] * p
        for k in range(SQ):
            a = win[k]
            for m in range(p):
                if a == 0:
                    gated += 1
                else:
                    acc[m] = (acc[m] + p16(a, filt[k * p + m], sh)) & MASK16
        for m in range(p):
            out.append((acc[m] + pin[x * p + m]) & MASK16)
    return out, gated


def gen_pe(outdir, seed, ncases=40):
    rng = random.Random(seed)
    hdr, fl, im, pi, po = [], [], [], [], []
    for n in range(ncases):
        while True:
            S = rng.randint(1, 12)
            q = rng.randint(1, 12 // S)
            p = rng.randint(1, 24)
            if S * q * p <= 224:
                break
        U = rng.randint(1, S)
        F = rng.randint(1, 12)
        sh = rng.randint(0, 15)
        if n == 0:
            S, q, p, U, F, sh = 12, 1, 18, 1, 3, 8     # NF = 216, full window
        if n == 1:
            S, q, p, U, F, sh = 1, 1, 1, 1, 7, 0       # p = 1 back-to-back accumulate
        if n == 2:
            S, q, p, U, F, sh = 3, 4, 18, 3, 4, 15     # SQ = 12, NF = 216
        nf = S * q * p
        nifm = ((F - 1) * U + S) * q
        zf = rng.choice([0.0, 0.5, 0.9])
        filt = [rand_val(rng, 0.05) for _ in range(nf)]
        ifm = [rand_val(rng, zf) for _ in range(nifm)]
        pin = [rand_val(rng, 0.1) for _ in range(F * p)]
        out, g = pe_model((S, q, p, U, F, sh), filt, ifm, pin)
        hdr.append("%x %x %x %x %x %x %x %x %x %x" % (S * q, U * q, p, nf, F, sh,
                                                       nifm, F * p, g, 0))
        fl += ["%04x" % v for v in filt]
        im += ["%04x" % v for v in ifm]
        pi += ["%04x" % v for v in pin]
        po += ["%04x" % v for v in out]
    wr(os.path.join(outdir, "pe_hdr.txt"), hdr)
    for nm, lst in (("pe_filt", fl), ("pe_ifm", im), ("pe_pin", pi), ("pe_pout", po)):
        wr(os.path.join(outdir, nm + ".hex"), lst)
    wr(os.path.join(outdir, "pe.args"), ["+NCASE=%d" % ncases])


def gen_gin(outdir, seed, npk=3000):
    rng = random.Random(seed)
    row_id = [rng.randrange(16) for _ in range(ROWS)]
    col_id = [rng.randrange(64) for _ in range(ROWS * COLS)]
    # bias toward hits: shrink ID ranges
    row_id = [rng.randrange(4) for _ in range(ROWS)]
    row_id[5] = 15
    col_id = [rng.randrange(6) for _ in range(ROWS * COLS)]
    en = [1 if rng.random() < 0.9 else 0 for _ in range(ROWS * COLS)]
    pk = []
    exp = [[] for _ in range(ROWS * COLS)]
    for n in range(npk):
        rt, ct = rng.randrange(5), rng.randrange(7)
        d = rng.randrange(1 << 16)
        pk.append("%x%02x%04x" % (rt, ct, d))
        for r in range(ROWS):
            if row_id[r] != rt:
                continue
            for j in range(COLS):
                i = r * COLS + j
                if en[i] and col_id[i] == ct:
                    exp[i].append(d)
    wr(os.path.join(outdir, "gin_ids.hex"),
       ["%x" % v for v in row_id] + ["%02x" % v for v in col_id] + ["%x" % v for v in en])
    wr(os.path.join(outdir, "gin_pk.hex"), pk)
    off, flat = [], []
    for e in exp:
        off.append("%08x" % len(flat))
        flat += ["%04x" % v for v in e]
    off.append("%08x" % len(flat))
    wr(os.path.join(outdir, "gin_off.hex"), off)
    wr(os.path.join(outdir, "gin_exp.hex"), flat)
    wr(os.path.join(outdir, "gin.args"), ["+NPK=%d +NEXP=%d" % (npk, len(flat))])


def gen_glb(outdir, seed, nops=6000):
    """Ops: port A and B issue concurrently; expected read data from a model memory.
    Each line: a_req a_we a_addr a_wdata b_req b_we b_addr b_wdata.  The TB retries
    a denied port-A op, so the model applies B first then A (A wins nothing in a collision)."""
    rng = random.Random(seed)
    mem = {}
    ops = []
    hot = [rng.randrange(27) for _ in range(3)]
    def addr():
        bank = rng.choice(hot) if rng.random() < 0.5 else rng.randrange(27)
        return bank * 2048 + rng.randrange(2048)
    for _ in range(nops):
        ops.append((rng.random() < 0.8, rng.random() < 0.5, addr(), rng.randrange(1 << 16),
                    rng.random() < 0.8, rng.random() < 0.5, addr(), rng.randrange(1 << 16)))
    exp = []
    for (ar, aw, aa, ad, br, bw, ba, bd) in ops:
        for (rq, we, ad_, dt) in ((br, bw, ba, bd), (ar, aw, aa, ad)):
            if not rq:
                continue
            if we:
                mem[ad_] = dt
            else:
                exp.append(mem.get(ad_, 0))
    wr(os.path.join(outdir, "glb_ops.hex"),
       ["%x %x %04x %04x %x %x %04x %04x" % tuple(int(v) for v in o) for o in ops])
    wr(os.path.join(outdir, "glb_exp.hex"), ["%04x" % v for v in exp])
    wr(os.path.join(outdir, "glb.args"), ["+NOPS=%d +NEXP=%d" % (nops, len(exp))])


# Layers for the system test (spec section 6)
LAYERS = {
    "L1": dict(C=8, M=4, H=16, W=16, R=3, S=3, U=1, t=4, q=1, p=2, Et=14, SH=8, RELU=1,
               zf=0.5, amp=1 << 11),
    "L2": dict(C=4, M=6, H=19, W=19, R=3, S=3, U=2, t=2, q=2, p=3, Et=9, SH=4, RELU=0,
               zf=0.4),
    "L3": dict(C=2, M=4, H=12, W=12, R=5, S=5, U=1, t=2, q=1, p=4, Et=4, SH=6, RELU=1,
               zf=0.6, amp=1 << 10),
}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("what", choices=["top", "rlc", "pe", "gin", "glb", "all"])
    ap.add_argument("--out", required=True)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--layer", default="L1")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    if a.what in ("rlc", "all"):
        gen_rlc(a.out, a.seed)
    if a.what in ("pe", "all"):
        gen_pe(a.out, a.seed)
    if a.what in ("gin", "all"):
        gen_gin(a.out, a.seed)
    if a.what in ("glb", "all"):
        gen_glb(a.out, a.seed)
    if a.what in ("top", "all"):
        names = list(LAYERS) if a.what == "all" else [a.layer]
        for nm in names:
            d = gen_top(a.out, nm, LAYERS[nm], a.seed)
            print(nm, d["info"])


if __name__ == "__main__":
    main()


def random_layer(rng):
    """A random layer that satisfies the spec 4.8 mapping limits and fits the GLB."""
    while True:
        R = rng.randint(1, 6); S = rng.randint(1, 6); U = rng.randint(1, min(S, 3))
        q = rng.randint(1, max(1, 12 // S)); p = rng.randint(1, 24)
        if S * q > 12 or S * q * p > 224:
            continue
        t = rng.randint(1, 12 // R)
        Et = rng.randint(1, 14); NET = rng.randint(1, 2); E = Et * NET
        F = rng.randint(1, 12)
        H = (E - 1) * U + R; W = (F - 1) * U + S
        NY = R + (Et - 1) * U
        if NY > 63:
            continue
        C = t * q * rng.randint(1, 3); M = p * rng.randint(1, 2)
        nI = C * H * W
        ps = -(-nI // 2048) * 2048
        if ps + M * E * F > 27 * 2048 or nI > 6000:
            continue
        return dict(C=C, M=M, H=H, W=W, R=R, S=S, U=U, t=t, q=q, p=p, Et=Et,
                    SH=rng.randint(0, 15), RELU=rng.randint(0, 1),
                    zf=rng.choice([0.0, 0.3, 0.6, 0.9]), amp=rng.choice([16, 1 << 10, 1 << 15]))
