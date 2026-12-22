# Stage 02 verification report

Golden model: `model/eyeriss_model.py` (pure Python). The oracle is `conv_ref`, a direct
convolution with the spec §2 arithmetic; RLC words come from `rlc_encode` (round-trip checked
with `rlc_decode` at generation). Expected zero-gated MAC counts come from the PE loop structure.
One command reruns everything in parallel: `tools/regress.sh` (≈3 min; vectors in `work/sim/vec`).
Raw RESULT lines: `sim/regress_results.txt`; random layer list: `sim/rand_layers.txt`.

Simulators: Icarus Verilog 14 (`iverilog -Wall -g2005`, 0 warnings on the RTL) for unit tests and a
cross-check of the system test; Verilator 5.049 (`--binary --timing`) for the system test, because
Icarus runs the 168-PE chip at ~70 cycles/s. Verilator `-Wall` lint: only PINCONNECTEMPTY
(4 intentionally unconnected ports: credit-counted FIFO `in_ready`s and `pe_array.busy`).

## Unit tests (Icarus)
| test | DUT | stimulus | result |
|---|---|---|---|
| tb_rlc | rlc_enc + rlc_dec | 60 streams, lengths 1–257, zero density 0–100 % (runs > 31), random stalls on all 4 handshakes | 509/509 words and 3,139/3,139 values bit-exact |
| tb_pe | pe | 40 random configs (S·q ≤ 12, p ≤ 24, S·q·p up to 216, U ≤ S, SH 0–15), zero density 0/50/90 %, random input gaps and pout back-pressure | 1,945/1,945 psums bit-exact; gated-MAC count equal in 40/40 cases |
| tb_gin | gin | random ID tables (row 5 unmatched), 10 % disabled PEs, 3,000 random tags, random PE ready | 11,903/11,903 deliveries in order; no partial multicast seen |
| tb_glb | glb | 6,000 cycles of concurrent random A/B ops, 3 hot banks | 4,813/4,813 reads correct; 420 same-bank collisions resolved |

## System test `tb_top` (full chip RTL: 168 PEs, 27 GLB bank models)
Host flow: config writes (558) → LOAD_IFMAP (RLC words) → RUN_LAYER (filter words) →
READ_OFMAP (RLC words), random input gaps (1/8) and output back-pressure (1/4). Checks: every
output word, the whole psum region in the GLB vs `conv_ref` (pre-ReLU), total zero-gated MACs
and total MAC issues summed over all 168 PEs.

| layer | shape | mapping | passes | out words | psums | gated MACs | MACs | result |
|---|---|---|---|---|---|---|---|---|
| L1 | C8 M4 16×16, 3×3, U1, ReLU, SH8 | t4 q1 p2 Et14 → 12×14 PEs | 4 (2 filter × 2 channel groups) | 131/131 | 784/784 | 28,704/28,704 | 56,448/56,448 | PASS |
| L2 | C4 M6 19×19, 3×3, U2, signed out, SH4 | t2 q2 p3 Et9 → 6×9 PEs | 2 | 162/162 | 486/486 | 7,032/7,032 | 17,496/17,496 | PASS |
| L3 | C2 M4 12×12, 5×5, U1, ReLU, SH6 | t2 q1 p4 Et4, 2 E tiles | 2 | 41/41 | 256/256 | 8,116/8,116 | 12,800/12,800 | PASS |
| D1 | C4 M4 16×16, 3×3 | t4 p2 Et14 (all 168 PEs, 1 channel group) | 2 | 134/134 | 784/784 | 14,088/14,088 | 28,224/28,224 | PASS |
| D2 | C4 M2 8×8 | t1 p2 Et6, 4 channel groups | 4 | 24/24 | 72/72 | 1,306/1,306 | 2,592/2,592 | PASS |
| D3 | C2 M2 8×8, small ints | t1 p1 Et6, 2 channel groups | 4 | 24/24 | 72/72 | 0/0 | 1,296/1,296 | PASS |
| R00–R39 | 40 random layers (`sim/rand_layers.txt`): R,S 1–6, U 1–3, q, p 1–24, t, Et 1–14, 1–2 E tiles, 1–3 channel groups, 1–2 filter groups, SH, ReLU, zero density 0–90 % | | | | | | | 40/40 PASS |

Icarus cross-check of the system test: L3 and D3 also pass in Icarus (`work/sim/tb_top_L3.log`,
`work/sim/tb_top_D3.log`).

**Total: 50/50 tests pass bit for bit** (`sim/regress_results.txt`).

What each acceptance item is exercised by (brief, acceptance 1):
- RLC compression and decompression: every system test loads the ifmap through `rlc_dec` and
  reads the ofmap through `rlc_enc` (L1: 337 input words, 131 output words, ~50 % zeros).
- Multicast by row and column ID: ifmap rows are delivered diagonally (tag (k, y'), col IDs
  r mod R + j·U), filter rows horizontally (tag (r, 0)), psums by column (tag (head, j)); tb_gin
  checks arbitrary ID tables.
- Row-stationary reuse: each filter row is loaded once per pass into the 224-entry SRAM and reused
  for all F outputs; ifmap values are reused S times through the ring; psums accumulate over the
  column chain (up to 12 rows) and across channel passes through the psum GIN.
- Zero gating: gated-MAC counts match the model exactly (e.g. 28,704 of 56,448 MAC cycles in L1).

Not covered: gate-level simulation (stage 02 is RTL only); RTL performance against Eyeriss's
throughput (the ifmap GIN delivers 1 value per cycle, so small layers are GIN-bound; e.g. L1 RUN
takes 4,319 cycles for 56,448 MACs).
