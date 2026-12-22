# PE hardening trials

Common settings: `config.mk` in this folder (nangate45, 5.0 ns clock, PLACE_DENSITY 0.60,
SRAM u_fspad placed by hand at (6, 6) MY, metal1–metal5 routing, PDN `pdn.tcl`,
pins `io.tcl`). Each trial: `tools/orfs.sh config.mk work/orfs/pe_<t> 16 generate_abstract
PE_W=<w> PE_H=<h>`, 16 cores each, trials run concurrently.
Metrics from `work/orfs/pe_<t>/logs/nangate45/pe/base/{5_2_route,6_report}.json` via
`tools/orfs_metrics.py`. Wall time = first `runs.txt` line (synthesis → routed GDS; the run then
stopped at 6_report on GUI-0077, fixed in tools/orfs.sh; resuming 6_report + abstract took 15–17 s).

| trial | die (µm) | core µm² | std-cell µm² | setup WNS (ns) | setup TNS | hold WS (ns) | routed DRC | wirelength (µm) | power (mW, indicative) | wall (s) | outcome |
|---|---|---|---|---|---|---|---|---|---|---|---|
| t1 | 140 × 140 | 18,258 | 12,034 | +1.876 | 0 | +0.002 | 0 | 62,436 | 4.29 | 173 | **chosen**: smallest that meets all criteria |
| t2 | 150 × 150 | 21,014 | 12,067 | +1.977 | 0 | +0.001 | 0 | 65,006 | 4.33 | 158 | pass |
| t3 | 160 × 160 | 23,993 | 12,077 | +1.933 | 0 | −0.006 | 0 | 68,435 | 4.33 | 153 | pass setup/DRC; hold WS slightly negative |
| t4 | 175 × 175 | 28,935 | 12,093 | +1.902 | 0 | −0.010 | 0 | 69,735 | 4.34 | 138 | pass setup/DRC; hold WS slightly negative |
| t5 | 130 × 130 | – | – | – | – | – | – | – | – | 30 | fail: GPL-0301 utilization 107 % at global placement |
| t6 | 125 × 125 | – | – | – | – | – | – | – | – | 23 | fail: MPL-0065 cells do not fit beside the SRAM |
| t7 | 120 × 120 | – | – | – | – | – | – | – | – | 24 | fail: MPL-0065 |

Power is the ORFS `report_power` estimate with default activity, indicative only.
