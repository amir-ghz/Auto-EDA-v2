# Stage 02 synthesis report

Tool: yosys 0.64 (ORFS container), `synth -flatten; dfflibmap; abc` on
NangateOpenCellLibrary_typical.lib; fakeram libs read as `-lib` blackboxes. Script:
`tools/synth.sh <module> [blackbox]`; the exact scripts are in `synth/*.synth.ys`, the raw
statistics in `synth/<block>.stat.txt` (every number below is read from those files).
NAND2-equivalent = std-cell area / 0.798 µm² (NAND2_X1 `area` in the liberty).
Std-cell area = yosys chip area − macro area (liberty `area` = LEF outline: fakeram45_256x16
3,155.026 µm², fakeram45_512x64 17,301.438 µm²).

## Per block
| block | std-cell area (µm²) | NAND2-eq | flops | macros | macro area (µm²) |
|---|---|---|---|---|---|
| pe | 10,877 | 13,631 | 1,087 | 1 x fakeram45_256x16 | 3,155 |
| gin | 14,669 | 18,383 | 1,668 | - | 0 |
| glb | 6,936 | 8,692 | 16 | 27 x fakeram45_512x64 | 467,139 |
| rlc_dec | 832 | 1,042 | 83 | - | 0 |
| rlc_enc | 889 | 1,114 | 114 | - | 0 |
| cfg_regs | 1,988 | 2,491 | 303 | - | 0 |
| ctrl | 1,302 | 1,632 | 99 | - | 0 |
| ifm_sender | 2,166 | 2,714 | 217 | - | 0 |
| filt_loader | 859 | 1,076 | 96 | - | 0 |
| psum_rd | 1,620 | 2,030 | 166 | - | 0 |
| psum_wr | 855 | 1,072 | 68 | - | 0 |
| readout | 2,080 | 2,606 | 241 | - | 0 |
| gon | 276 | 346 | 0 | - | 0 |
| pe_array | 5,139 | 6,440 | 0 | - | 0 |
| eyeriss_top | 63,157 | 79,144 | 6,118 | 27 x fakeram45_512x64 | 467,139 |

Chip totals (eyeriss_top synthesized with `pe` as a blackbox, plus 168 x pe):
| quantity | value | formula |
|---|---|---|
| PE std-cell area | 10,877.3 µm² | pe.stat.txt chip area − 1 × 3,155.0 (fakeram45_256x16 LEF 77.71 × 40.60) |
| PE NAND2-eq | 13,631 | / 0.798 µm² (NAND2_X1 area, NangateOpenCellLibrary_typical.lib) |
| top-level std-cell area (excl. PEs) | 63,156.9 µm² | eyeriss_top.stat.txt chip area − 27 × 17,301.4 (fakeram45_512x64 LEF 152.57 × 113.40) |
| top-level NAND2-eq | 79,144 | |
| **chip logic area** | **1,890,539 µm²** | 168 × PE + top |
| **chip logic, NAND2-eq** | **2,369k** | (published Eyeriss: 1,852k at 65 nm) |
| SRAM macro area | 997,183 µm² | 168 × 3,155.0 + 27 × 17,301.4 |

`eyeriss_top` includes `glb`, the 3 GINs, controller, codec and `pe_array` muxes; `pe` is a
blackbox there (it becomes a hardened macro in stage 03). Sub-block rows are synthesized
standalone, so they do not add up exactly to `eyeriss_top` (cross-boundary optimization).

## Latch check
`select -list t:$dlatch t:$adlatch t:$dlatchsr` after `proc`, and `t:$*latch*` after `synth`:
empty for all 15 synthesized modules (`work/synth/<block>/latch_check*.txt`). 0 latches.

## Unintended logic removal check
Flop counts match what the RTL stores (counts from the stat files):
| block | flops | expected from RTL |
|---|---|---|
| pe | 1,087 | ifmap spad 192 + psum spad 384 + 4 FIFOs 224 data + pointers + MAC pipeline 62 + FSM 42 ≈ 950–1,100 |
| gin | 1,668 | ID tables 12×4 + 168×6 = 1,056, plus 12 X-bus FIFOs (2 × 22 b + pointers) ≈ 600 |
| eyeriss_top | 6,118 | 3 × gin (5,004) + cfg 303 + engines ≈ 900 |
Each PE keeps its `fakeram45_256x16`; `eyeriss_top` keeps 27 `fakeram45_512x64` and 168 `pe`
instances. The yosys logs show no "removing unused" of named storage; only ABC informational
warnings (`work/synth/*/synth.log`).

## Comparison note
2,369k NAND2-eq is the std-cell logic of this design at 45 nm (SRAM macros excluded). The
published 1,852k is for the 65 nm chip; the two are logic-size estimates of different
implementations and are compared only in stage 05.
