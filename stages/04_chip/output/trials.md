# Chip trials

Config: `config/config.mk` (+ `constraint.sdc`, `macro_place.tcl`, `pdn.tcl`, `io.tcl`); knobs passed
on the make line. Every trial: `tools/orfs.sh config/config.mk work/orfs/<trial> 32 finish ...`.
Metrics from `work/orfs/<trial>/logs/nangate45/eyeriss/base/*.json` via `tools/orfs_metrics.py`,
hold violation count from `6_finish.rpt`, hold buffers from `4_1_cts.log` (RSZ-0032).
All trials: 168 PE + 27 GLB macros = 195 (`reports/macro_place_check.txt`), 5.0 ns clock.

| trial | PE pitch (µm) | die (µm) | density | hold margin (ns) | std-cell µm² | setup WNS (ns) | hold WS (ns) | hold viol. | routed DRC | wirelength (m) | hold bufs | wall (s) | outcome |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| chip_fp | 172 | 2480 | – | – | – | – | – | – | – | – | – | 92 | floorplan fail: PDN-0006 (old PE abstract obstructed metal6) → back to stage 03 |
| chip_fp2 | 172 | 2480 | 0.35 | – | – | – | – | – | – | – | – | 100 + 686 | floorplan + placement fit check passed (new PE abstract) |
| cA | 172 | 2480 | 0.35 | 0 | – | – | – | – | – | – | – | – | stopped (duplicate of chip_fp2, which was 5 min ahead) |
| cA′ (= chip_fp2 → finish) | 172 | 2480 | 0.35 | 0 | 95,484 | +2.283 | −0.020 | 11 | 0 | 6.34 | 212 | 680 | fail: hold |
| cB | 172 | 2480 | 0.55 | 0 | 95,152 | +2.125 | −0.007 | 3 | 0 | 6.30 | 323 | 1,726 | fail: hold |
| cC | 180 | 2600 | 0.35 | 0 | 95,913 | +2.147 | −0.004 | 2 | 0 | 6.50 | 218 | 1,662 | fail: hold |
| cD | 172 | 2480 | 0.35 | 0.10 | – | – | – | – | – | – | 19,220 | 45 | fail: RSZ-0060 max buffer count at CTS |
| cE | 172 | 2480 | 0.35 | 0.04 | 100,405 | +2.264 | +0.010 | 0 | 0 | 6.36 | 6,365 | 703** (from CTS) | pass (timing/DRC), but 99 max-cap + 1 max-slew DRVs found in stage 05 |

| cF | 172 | 2480 | 0.35 | 0.04 (+ CAP/SLEW_MARGIN 25) | 102,709 | +2.295 | +0.027 | 0 | 0 | 6.32 | – | 824 (from 3_4) | DRC/timing pass, but 129 max-cap DRVs (cE: 99); not chosen |
| **cG** | **172** | **2480** | **0.35** | **0.04** + post-GRT repair 400 µm / 40 % / 20 % | **114,334** | **+2.273** | **+0.010** | **0** | **0** | **6.41** | +7,566 repair bufs | **912** (from GRT) | **pass, 0 max-cap / 0 max-slew: final** |
| cH | 172 | 2480 | 0.35 | 0.04 + post-GRT repair 250 µm / 40 % / 20 % | 129,840 | +2.244 | +0.019 | 0 | 0 | 6.51 | +17,166 repair bufs | 1,123 | pass, 0 / 0 DRVs; more buffers and area than cG |
| cI | 172 | 2480 | 0.35 | 0.04 + post-GRT repair 300 µm / 50 % / 30 % | 126,553 | +2.277 | +0.026 | 0 | 0 | 6.47 | +14,787 repair bufs | 1,167 | pass, 0 / 0 DRVs; more buffers and area than cG |

cD and cE reuse cA′'s placement (results up to `3_place` copied with timestamps kept, so make
resumes at CTS); cF reuses it up to global placement and resumes at 3_4 resizing.
Electrical DRVs (max cap / max slew from `6_report.json`): cE 99 / 1, cF 129 / 1, cG/cH/cI 0 / 0;
cG–cI reuse cE's post-CTS state and resume at global route with `config/post_grt_repair.tcl`. cE/cF DRVs were all on the
quasi-static `cfg_*` broadcast nets (see stage 05 report). Wall time is the `runs.txt` line of each run; trials ran concurrently
(up to 4 × 32 cores). Std-cell area includes tap cells, excludes fill.
