# Eyeriss-45 spec (clean-room, from `input/eyeriss_brief.md`)

Clean-room re-implementation of the Eyeriss CNN accelerator (JSSC 2017, ISCA 2016) on nangate45.
Only the published description is used. Where the papers leave a detail open, the choice made here
is marked **[choice]** with its reason.

## 1. Architecture at a glance

```
 host ──cfg_we/addr/wdata──► cfg_regs ──► ctrl (layer loop, pass loop, tag + address generation)
 host ──in_data[63:0]──► rlc_dec ──► GLB port A (ifmap)          ▲
                     └─► filter words ─► GIN-filter ──┐           │ status: busy
 GLB port A ─► ifmap sender ─► GIN-ifmap ──┐          │
 GLB port B ─► psum reader ─► GIN-psum ──┐ │          │
                                         ▼ ▼          ▼
                    PE array 12 rows × 14 cols (psum chains run bottom→top in each column)
                                         │ row 0 psum out
                                         ▼
                    GON (column mux) ─► psum writer ─► GLB port B
 GLB port B ─► readout ─► ReLU ─► rlc_enc ─► out_data[63:0] ──► host
```

- 168 PEs (12 × 14), 16-bit fixed point, row-stationary (RS) dataflow.
- GLB: 27 banks × 4 KB = 108 KB, two logical ports (A: ifmap, B: psum).
- Three global input networks (filter, ifmap, psum) with (row ID, col ID) multicast, one
  global output network (GON), local vertical PE-to-PE psum links.
- RLC codec, 64-bit words, on the off-chip ifmap input and ofmap output.
- Zero gating in every PE: a zero ifmap value disables the filter-SRAM read, the multiplier
  operand registers and the accumulator write.

## 2. Arithmetic (bit-exact definition used by RTL and golden model)

- Data: 16-bit two's complement for ifmap, weight, psum, ofmap.
- Product: `p32 = a * w` (signed 16×16 → 32). `p16 = (p32 >>> SH)[15:0]`, `SH` ∈ 0..15
  (config). Accumulate: `acc = (acc + p16) mod 2^16`. **[choice]** Eyeriss accumulates 16-bit
  psums; the papers do not state the rounding, so truncation after an arithmetic shift is used.
- Because all additions are mod 2^16, the result is independent of accumulation order:
  `O[m][e][f] = Σ_{c,r,s} p16(I[c][e·U+r][f·U+s], W[m][c][r][s]) mod 2^16`.
- Readout: optional ReLU (`RELU` config bit) on the signed 16-bit value, then RLC encode.

## 3. RLC format (64-bit word)

| bits | 4:0 | 20:5 | 25:21 | 41:26 | 46:42 | 62:47 | 63 |
|---|---|---|---|---|---|---|---|
| field | run0 | level0 | run1 | level1 | run2 | level2 | term |

- A pair (run, level) expands to `run` zeros followed by `level`. Encoder: zeros extend the run
  up to 31; a zero arriving at run = 31 emits (31, 0); a trailing run of k zeros emits (k−1, 0).
- Three pairs per word, unused trailing pairs are 0, `term` = 1 on the last word of a stream.
- The decoder is told the value count N (config) and discards anything after N values in the
  last word. **[choice]** Eyeriss packs 3 × (5b run, 16b level) + 1 term bit into 64 bits; the
  stream length is known from the layer shape, so a count is the simplest stop condition.

## 4. Blocks and interfaces

All handshakes are valid/ready: a transfer happens on a rising clock edge when both are 1.
Every PE-macro boundary signal is registered on the PE side (FIFO full/empty flags and FIFO
outputs), so top-level paths are flop → wire/logic → macro-pin.

### 4.1 `pe` — the repeated block (hardened once as a macro)

| port | dir | width | meaning |
|---|---|---|---|
| clk, rst_n | in | 1 | clock, async-assert/sync-deassert reset (active low) |
| start | in | 1 | pulse: begin a pass (accepted when `en`=1) |
| en | in | 1 | PE is part of the active PE set this pass |
| cfg_sq | in | 4 | S·q, window size in values (1..12) |
| cfg_uq | in | 4 | U·q, values dropped per output (1..12) |
| cfg_p | in | 5 | filters per PE (1..24) |
| cfg_nf | in | 8 | S·q·p, filter values per PE (1..224) |
| cfg_f | in | 10 | outputs per row F |
| cfg_sh | in | 4 | product shift SH |
| filt_{valid,data[15:0],ready} | in/in/out | | filter values (LOAD phase) |
| ifm_{valid,data[15:0],ready} | in/in/out | | ifmap values, order: column w, then channel |
| pin_{valid,data[15:0],ready} | in/in/out | | psum from the PE below (or psum GIN / zero source) |
| pout_{valid,data[15:0],ready} | out/out/in | | psum to the PE above (or GON) |
| busy | out | 1 | PE is in a pass |

Storage (matches the brief, 520 B per PE):
- filter spad 224 × 16 b → `fakeram45_256x16` (256 words, 32 unused) **[choice]** one SRAM per PE
  as in Eyeriss (its filter spad is SRAM); 256x16 is the smallest fakeram that holds 224 × 16.
- ifmap spad 12 × 16 b → flip-flops (ring buffer, combinational read).
- psum spad 24 × 16 b → flip-flops (accumulators `acc[0..23]`).
- I/O FIFOs (flops): filt 2 deep, ifm 4 deep, pin 4 deep, pout 4 deep. **[choice]** Eyeriss PEs
  have I/O FIFOs; depths are not published.

Behaviour per pass (1-D row primitive, p filters × q channels):
1. LOAD: pop `cfg_nf` filter values into SRAM address 0..nf−1. Order (s, cq, m) with m fastest:
   `addr = (s·q + cq)·p + m`.
2. For x = 0..F−1:
   - FILL: ifmap ring (12 entries, indices mod S·q) accepts values while it holds < S·q.
   - MAC: for k = 0..S·q−1, m = 0..p−1: `a = ring[(base+k) mod Sq]`, `w = sram[k·p+m]`;
     if a ≠ 0: `acc[m] += p16(a,w)`; if a = 0 the SRAM read, operand register load and acc
     write are gated (no switching; result identical). Pipeline: issue → SRAM read/operand
     register → multiply register → shift+accumulate. 1 MAC/cycle.
   - OUT: for m = 0..p−1: pop pin, push `acc[m] + pin` to pout, clear acc[m].
     Then `base += U·q (mod Sq)` and drop U·q entries.
3. Return to IDLE after output F−1.

### 4.2 `gin` — global input network (×3: filter, ifmap, psum)

Two-level bus as in Eyeriss: one Y-bus feeding 12 X-buses (one per PE row).
- Input: `{valid, row_tag[3:0], col_tag[5:0], data[15:0], ready}` from the controller.
- Y-bus: row r matches when `row_tag == row_id[r]`. The packet is pushed into every matching
  row's 2-deep X-bus FIFO in the same cycle; `ready = AND_r(!match_r | !full_r)`; a packet with
  no match is dropped.
- X-bus r: PE (r,j) matches when `col_tag == col_id[r][j]` and `en[r][j]`. Delivery happens to
  all matching PEs in the same cycle, only when all of them are ready (no partial delivery).
- ID registers: `row_id[12] × 4 b`, `col_id[168] × 6 b`, written through `cfg_regs`.

### 4.3 `gon` — global output network
Mux over the 14 row-0 PE `pout` ports, column selected by the psum writer (order x, j, m).

### 4.4 `pe_array`
12 × 14 `pe` instances, three GIN X-bus fan-outs, and the psum chain per column:
`pin(r,j) = (r == head) ? (first_pass ? {valid=1,data=0} : gin_psum(r,j)) : pout(r+1,j)`,
`head = ROWS_ACT − 1`; row 0 `pout` goes to the GON. `en(r,j) = r < ROWS_ACT && j < COLS_ACT`.

### 4.5 `glb` — global buffer
- 27 × `fakeram45_512x64` (512 × 64 b = 4 KB, exactly the brief's bank). **[choice]**
- Address space: 16-bit-value units, 16 bits. `bank = a[15:11]` (0..26), `row = a[10:2]`,
  `lane = a[1:0]`. Writes are single values via the 64-bit write mask.
- Port A (ifmap load writes / ifmap reads), port B (psum reads / writes / readout reads).
  Each port does ≤ 1 access per cycle; on a same-bank collision B wins and A retries
  (`a_gnt`=0). Read latency 1 cycle (registered output in the bank), data returned with a
  `rvalid` the next cycle. The host places ifmap and psum regions in different banks.

### 4.6 `rlc_dec`, `rlc_enc`
- `rlc_dec`: in `{valid, data[63:0], ready}` → out `{valid, data[15:0], ready}`; `start`, `count`.
- `rlc_enc`: in `{valid, data[15:0], last, ready}` → out `{valid, data[63:0], ready}`.

### 4.7 `cfg_regs` and `ctrl`
- Host port: `cfg_we, cfg_addr[11:0], cfg_wdata[31:0]`; `busy` status out.
- Register map (word addresses):

| addr | name | bits | meaning |
|---|---|---|---|
| 0x000 | CMD | 2 | write 1 = LOAD_IFMAP, 2 = RUN_LAYER, 3 = READ_OFMAP |
| 0x001 | N_LOAD | 16 | ifmap values to decode into GLB |
| 0x002 | IFM_BASE | 16 | GLB address of ifmap region |
| 0x003 | PS_BASE | 16 | GLB address of psum region |
| 0x004 | N_OUT | 16 | ofmap values to read out |
| 0x005 | SQ, UQ, P, NF | 4,4,5,8 | PE config (packed) |
| 0x006 | F, SH, RELU | 10,4,1 | |
| 0x007 | ROWS_ACT, COLS_ACT, NK, Q | 4,4,4,4 | t·R, Et, t, q |
| 0x008 | NY, WU | 6,10 | ifmap rows per channel group R+(Et−1)U, columns used (F−1)U+S |
| 0x009 | NET, NMG, NCG | 8,8,8 | E tiles, filter groups, channel groups |
| 0x00A | W | 16 | ifmap row stride |
| 0x00B | HW | 16 | ifmap channel stride |
| 0x00C | IFM_CG_STRIDE | 16 | t·q·H·W |
| 0x00D | IFM_ET_STRIDE | 16 | Et·U·W |
| 0x00E | PS_M_STRIDE | 16 | E·F |
| 0x00F | PS_MG_STRIDE | 16 | p·E·F |
| 0x010 | PS_ET_STRIDE | 16 | Et·F |
| 0x011 | FILT_N | 16 | filter values per pass = ROWS_ACT·NF |
| 0x012 | IFM_K_STRIDE | 16 | q·H·W (stride between stacked channel groups) |
| 0x200+16·g+r | ID | 4 | row_id of row r for GIN g (g = 0 filter, 1 ifmap, 2 psum) |
| 0x400+256·g+i | ID | 6 | col_id of PE i = r·14+j for GIN g |

- Host computes all derived values (no dividers or multipliers in the controller).
  **[choice]** Eyeriss is also configured per layer by a host through a scan chain.
- LOAD_IFMAP: in-port words → rlc_dec → GLB port A at IFM_BASE.. (N_LOAD values).
- RUN_LAYER: `for et < NET: for mg < NMG: for cg < NCG: pass`. One pass:
  1. pulse `start` to all PEs;
  2. filter loader: FILT_N values from the in port (4 per word, pass starts on a new word),
     value n goes to row `r = n / NF` with tag (r, 0);
  3. ifmap sender: `for w < WU: for k < NK: for y' < NY: for cq < Q`: read
     `I[c][y][w]`, c = cg·t·q + k·q + cq, y = et·Et·U + y'; tag (k, y');
  4. psum reader (cg > 0 only): `for x < F: for j < COLS_ACT: for m < P`: read
     `P[mg·p+m][et·Et+j][x]`, tag (ROWS_ACT−1, j); for cg = 0 the head row gets zeros;
  5. psum writer: same order from the GON, writes back to the same addresses;
  6. pass ends when the writer has written COLS_ACT·F·P values.
- READ_OFMAP: N_OUT values from PS_BASE in order (m, e, f) → ReLU → rlc_enc → out port.

### 4.8 RS mapping (what the host programs)

Logical PE set = R × Et (filter row i, output row j); NK = t copies stacked vertically, copy k
holds channel group k. Physical row `r = k·R + i`. The column psum chain therefore sums over
all filter rows of all t·q channels of the pass. ID tables:

| GIN | row_id[r] | col_id[r][j] | tag sent |
|---|---|---|---|
| filter | r | 0 | (r, 0) — horizontal broadcast of filter row i |
| ifmap | k = r / R | (r mod R) + j·U | (k, y') — diagonal multicast of ifmap row y' |
| psum | r | j | (ROWS_ACT−1, j) — psum into the column head |

Inactive rows/columns: `en` = 0 and row_id = 15 (never matched).
Limits: S·q ≤ 12, p ≤ 24, S·q·p ≤ 224, t·R ≤ 12, Et ≤ 14, U ≤ S, NY ≤ 64, C % (t·q) = 0,
M % p = 0, E % Et = 0, ifmap + psum fit in the GLB (55,296 values).

## 5. Memory map summary

| Memory (brief) | Size | Implementation | Count | Reason |
|---|---|---|---|---|
| filter spad | 224 × 16 b | `fakeram45_256x16` | 168 | SRAM as in Eyeriss; smallest fit |
| ifmap spad | 12 × 16 b | DFF | 168 × 192 b | 12 entries, read every cycle, too small for SRAM |
| psum spad | 24 × 16 b | DFF | 168 × 384 b | accumulators read+written every cycle |
| GLB bank | 4 KB | `fakeram45_512x64` | 27 | exact 4 KB, 64-bit = RLC word width |
| PE FIFOs | 14 × 16 b | DFF | 168 | tiny |
| GIN X-bus FIFOs | 2 × 26 b | DFF | 3 × 12 | |
| ID tables | 3 × (168 × 6 b + 12 × 4 b) | DFF | 3168 b | config bits |

## 6. Verification plan

Golden model `model/eyeriss_model.py` (pure Python, ints only):
- `conv_ref`: direct convolution with the §2 arithmetic (the oracle).
- `rlc_encode` / `rlc_decode`: the §3 format.
- `map_layer`: checks the §4.8 limits, produces register writes, ID tables, the input word
  stream (RLC ifmap + per-pass filter words), the expected output word stream, and the
  expected number of zero-gated MAC cycles (from the PE loop structure).

Unit tests (`tb/`), each compares against model-generated vectors bit for bit:
| test | block | checks |
|---|---|---|
| tb_rlc | rlc_enc, rlc_dec | random streams (zero density 0–90 %, runs > 31), encode words equal model, decode values equal input |
| tb_pe | pe | random configs (S, q, p, U, SH), random data incl. zeros, back-pressure on pout and gaps on inputs; psums equal model; gated-MAC count equals model |
| tb_gin | gin | random ID tables and tags; per-PE delivered sequences equal model's multicast sets, random PE back-pressure |
| tb_glb | glb | random port A/B traffic incl. same-bank collisions vs a Python-free reference array inside the TB |

System test `tb_top` (full 168-PE chip RTL with SRAM models): host drives cfg writes and word
streams from files; the ofmap word stream must equal the model; GLB psum region equals
`conv_ref`; gated-MAC count equals model. Layers:
- L1: C=8, M=4, H=W=16, R=S=3, U=1, t=4, q=1, p=2, Et=14 → 12 rows × 14 cols active, 2 channel
  passes (psum GIN read-back), 2 filter groups, ifmap ~50 % zeros, ReLU on.
- L2: C=4, M=6, H=W=19 (E=F=9 with U=2), R=S=3, t=2, q=2, p=3, Et=9 (partial columns), SH=4,
  ReLU off (signed output), multiple E tiles not needed.
- L3: R=S=5, U=1, t=2, q=1, p=4, E=8 tiled as Et=4 (2 E tiles), 1 channel group.

## 7. Physical plan (first estimate; refined in stages 02–04)

| block | estimate | basis |
|---|---|---|
| PE logic | ~8,000 µm² | 800 flops × 4.5 µm² + 16×16 multiplier + muxes (nangate45 lib areas) |
| PE SRAM | 3,155 µm² | 77.71 × 40.60 µm (`fakeram45_256x16.lef`) |
| PE macro | ~150 × 140 µm | ~55 % utilization |
| PE array | 168 macros | 14 × ~175 µm × 12 × ~165 µm ≈ 2.45 × 2.0 mm incl. 25 µm channels |
| GLB | 27 × 17,301 µm² = 0.467 mm² | 152.57 × 113.40 µm (`fakeram45_512x64.lef`), 2 rows below the array |
| top logic | ~0.1 mm² | ID tables 3168 flops + controller + GIN FIFOs + codec |

First die: about 2.8 × 2.8 mm; 195 macros (168 PE + 27 GLB). PE macro uses metal1–metal5 with
power pins on metal5; the chip connects it with metal6 straps under the metal7 grid.
Clock: 5.0 ns (200 MHz) at both levels.
