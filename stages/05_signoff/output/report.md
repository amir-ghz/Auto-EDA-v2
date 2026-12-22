# Eyeriss-45 signoff report

Clean-room RTL re-implementation of MIT Eyeriss (JSSC 2017) taken to a routed layout on the
open nangate45 kit (FreePDK45 + Nangate cells, fakeram45 SRAM models), and compared with the
published 65 nm chip. Final chip run: `work/orfs/chip_cG` (merged GDS `results/nangate45/eyeriss/base/6_final.gds`).

All measured numbers were re-read in this stage from the final databases by `tools/signoff.tcl`
(OpenROAD: 6_final.odb + 6_final.sdc + 6_final.spef + liberty), written to `signoff/chip.json` and
`signoff/pe.json`, and collected by `tools/make_metrics.py` into `metrics.json`, which names the
source of each value. Published values come from `stages/01_spec/output/targets.json`.

![die](die.png)

**Figure.** Routed Eyeriss-45 die (2480 × 2480 µm, no I/O pads), rendered from the merged GDS with KLayout
(`tools/render_gds.py`, platform layer colours) and labelled with `tools/annotate_die.py`. Red: the 12 × 14 array of
hardened PE macros (140 × 140 µm each, 172 µm pitch); the blank rectangle in each PE is its
fakeram45_256x16 filter scratchpad, which has no internal layout. Blue: the 27 GLB banks
(fakeram45_512x64, 4 KB each). Green: strip holding most of the controller, RLC codec and GIN/GON logic;
the rest of the top-level logic (per-PE multicast ID registers and compares) sits in the 32 µm channels.

## Comparison with the published chip

Published, measured (45 nm) and scaled values are kept in separate columns. Scaled area =
45 nm area × (65/45)² = × 2.0864; it is an area-only normalization, labeled *scaled*.

| metric | published (65 nm) | measured, this build (45 nm) | scaled to 65 nm | source of measured value |
|---|---|---|---|---|
| logic size | 1,852 k NAND2-eq, all std cells incl. register scratchpads (ISSCC 2016); 1,176 k logic only (JSSC 2017 Table IV) | **2,645 k NAND2-eq** (post-route std cells incl. register scratchpads, 2,110,569 µm²; compare with 1,852 k); 2,369 k at synthesis | – (gate counts are node-independent) | 168 x pe + top; NAND2_X1 = 0.798 µm²; synthesis: stages/02_rtl/output/synth.md |
| core area | 12.25 mm² (3.5 × 3.5 mm) | **6.047 mm²** (2459.9 × 2458.4 µm) | **12.62 mm² (scaled)** | stages/05_signoff/output/signoff/chip.json |
| die area | 16.0 mm² (4.0 × 4.0 mm, with I/O pads) | 6.150 mm² (2480 × 2480 µm, no pads) | 12.83 mm² (scaled; no pads, not comparable) | stages/05_signoff/output/signoff/chip.json |
| clock | 200 MHz | **200 MHz met**: setup WNS +2.273 ns, TNS 0.0, hold WS +0.0097 ns at 5.0 ns (typical corner) | – | stages/05_signoff/output/signoff/chip.json |
| max clock implied by WNS | – | 367 MHz (1000 / (5.0 − WNS); not re-run at that clock) | – | stages/05_signoff/output/signoff/chip.json (1000 / (5.0 - WNS)) |
| power | 278 mW (measured silicon, 1.0 V, 200 MHz, AlexNet CONV) | 827 mW **indicative estimate only** (see below) | – | signoff/chip.json.power.txt + 168 × signoff/pe.json.power.txt |
| PEs | 168 (12 × 14) | 168 PE macros (12 × 14) | – | stages/05_signoff/output/signoff/chip.json |
| GLB | 108 KB in 27 banks | 27 × fakeram45_512x64 = 108 KB | – | stages/05_signoff/output/signoff/chip.json |
| peak throughput | 168 MAC/cycle = 33.6 GMAC/s at 200 MHz | 168 MAC/cycle by construction (one MAC per PE) = 33.6 GMAC/s at the met 200 MHz | – | RTL (rtl/pe.v); timing above |

Power: the chip-level analysis (105.8 mW: top-level logic, clock tree, 27 GLB SRAMs) cannot see
inside the PE macros, because the PE abstract (`pe_typ.lib`, from `write_timing_model`) has no power
data. Each PE was analysed in its own run (4.29 mW incl. its SRAM). The total 827 mW = 105.8 + 168 × 4.29
uses OpenSTA's default switching activity at the 1.1 V typical corner, not a workload, and fakeram
SRAM power models. It is an indicative post-route estimate and is not a match to the measured silicon.

## Acceptance criteria (`targets.json`)

| id | criterion | status | evidence |
|---|---|---|---|
| A1 | bit-exact simulation vs golden model: multi-channel 2-D conv with RLC, multicast by row/col ID, RS reuse, zero gating | **met** | 50/50 tests pass bit for bit (`stages/02_rtl/output/sim/regress_results.txt`, `verify.md`): 4 unit tests, 6 named layers incl. L1 (8 channels, 12 × 14 PEs, 4 passes, 28,704 zero-gated MACs counted and matched), 40 random layers |
| A2a | PE hardened once as a macro | **met** | `stages/03_blocks/output/pe/` (pe.lef, pe_typ.lib, pe.gds): 0 routed DRC, setup WNS +1.875 ns, hold +0.0018 ns (`signoff/pe.json`) |
| A2b | chip with all PEs and GLB banks routed, 0 detailed-router DRC violations | **met** | 168 PE + 27 GLB macros; detailed-route DRC = 0 (`signoff/chip_5_2_route.json`); routed DRC report empty |
| A2c | WNS ≥ 0 at 5.0 ns | **met** | setup WNS +2.273 ns, TNS 0.0 (`signoff/chip.json`, recomputed from SPEF) |
| A3a | logic size in NAND2-eq measured at 45 nm | **met** | 2,645 k NAND2-eq post-route (168 × 11,956.4 µm² PE + 101,893.7 µm² top, / 0.798 µm²) |
| A3b | core area at 45 nm; scaled value labeled with formula | **met** | 6.047 mm² measured; 12.62 mm² scaled = × (65/45)² |
| A4 | power only as an indicative post-route estimate | **met** | reported as indicative, with method and limits above |

## Other signoff observations

- Hold: worst hold slack +0.0097 ns with SPEF (0 violations) after the hold-margin fix in stage 04.
- Antenna: 0 pin and 0 net violations (`5_2_route.log`, ANT-0001/0002).
- IR drop (ORFS static analysis, `stages/04_chip/output/reports/6_report.json`): worst VDD drop 3.5 mV, worst VSS rise 4.0 mV at 1.1 V.
- Electrical rules: 0 max-capacitance and 0 max-slew violations with SPEF (`signoff/drv.txt`, OpenSTA
  `report_check_types` + violation counts). The first final run (cE) had 99 max-cap and 1 max-slew
  violations on the `cfg_*` broadcast nets; they were removed by a second post-global-route repair pass
  (`stages/04_chip/output/config/post_grt_repair.tcl`, trial cG).
- Achieved throughput on the test layers is far below peak: L1 runs 56,448 MACs in 4,319 cycles = 13.1 MAC/cycle,
  because the ifmap GIN in this design delivers one value per cycle and the test layers are small (few
  filters per PE). The published chip's throughput on AlexNet is not reproduced or claimed here.

## What was not checked

- LVS: not run. The fakeram45 SRAMs are LEF/liberty abstracts without transistor layout, so a full LVS is not possible on this kit.
- KLayout DRC: the FreePDK45 deck on the 140 µm PE did not finish within 30 min (stage 03 RUNLOG); it was not run on the chip. Routing DRC is the detailed router's own check.
- Timing corners: only the typical liberty (1.1 V, 25 °C) exists for these libraries in the flow; no slow/fast corner, no OCV derates.
- Gate-level or post-layout simulation: not run; functional verification is at RTL (stage 02).
- SRAMs are fakeram45 models (timing/area only), not real compiled memories.
- No I/O pads, ESD, package, or off-chip DRAM interface; the published die includes pads.
- Power is not workload-based (no VCD/SAIF from simulation).
- Full AlexNet layers were not simulated; layers larger than the GLB need host-side tiling (spec §4.8).
- Yosys merged the 12 identical per-row copies of the PE start/reset/config register in `pe_array.v` into one (functionally identical; RTL simulations include the per-row registers).

## Differences from the published design (by construction)

- Process: 45 nm open kit vs TSMC 65 nm LP; typical corner 1.1 V vs measured 1.0 V.
- Filter spad uses a 256 × 16 fakeram (224 entries used). Psum arithmetic is 16-bit with truncation after a configurable shift (spec §2); Eyeriss's exact rounding is not published.
- Zero gating is data gating (SRAM CE, operand and accumulator enables); cycle count unchanged, as in Eyeriss.
- Configuration through an addressed register port instead of a scan chain; the host computes strides and ID tables.
- One value per cycle per GIN; Eyeriss's GIN widths and the exact PE/FIFO sizes beyond the spads are not reproduced.
