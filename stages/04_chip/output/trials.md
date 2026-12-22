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
| **cE** | **172** | **2480** | **0.35** | **0.04** | **100,405** | **+2.264** | **+0.010** | **0** | **0** | **6.36** | **6,365** | **703** (from CTS) | **pass: final** |

cD and cE reuse cA′'s placement (results up to `3_place` copied with timestamps kept, so make
resumes at CTS). Wall time is the `runs.txt` line of each run; trials ran concurrently
(up to 4 × 32 cores). Std-cell area includes tap cells, excludes fill.
