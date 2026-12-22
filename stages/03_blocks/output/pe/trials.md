# PE hardening trials

Common settings: `config.mk` in this folder (nangate45, 5.0 ns clock, PLACE_DENSITY 0.60,
SRAM u_fspad placed by hand at (6, 6) MY, PDN `pdn.tcl`, pins `io.tcl`). Routing-layer cap
and PDN differ between trial groups (see the notes column). Each trial: `tools/orfs.sh config.mk work/orfs/pe_<t> 16 generate_abstract
PE_W=<w> PE_H=<h>`, 16 cores each, trials run concurrently.
Metrics from `work/orfs/pe_<t>/logs/nangate45/pe/base/{5_2_route,6_report}.json` via
`tools/orfs_metrics.py`. Wall time = first `runs.txt` line (synthesis → routed GDS; the run then
stopped at 6_report on GUI-0077, fixed in tools/orfs.sh; resuming 6_report + abstract took 15–17 s).

| trial | die (µm) | core µm² | std-cell µm² | setup WNS (ns) | setup TNS | hold WS (ns) | routed DRC | wirelength (µm) | power (mW, indicative) | wall (s) | outcome |
|---|---|---|---|---|---|---|---|---|---|---|---|
| t1 | 140 × 140 | 18,258 | 12,034 | +1.876 | 0 | +0.002 | 0 | 62,436 | 4.29 | 173 | first pick; later found to route on metal6 (cap ignored), rejected in stage 04 |
| t2 | 150 × 150 | 21,014 | 12,067 | +1.977 | 0 | +0.001 | 0 | 65,006 | 4.33 | 158 | pass |
| t3 | 160 × 160 | 23,993 | 12,077 | +1.933 | 0 | −0.006 | 0 | 68,435 | 4.33 | 153 | pass setup/DRC; hold WS slightly negative |
| t4 | 175 × 175 | 28,935 | 12,093 | +1.902 | 0 | −0.010 | 0 | 69,735 | 4.34 | 138 | pass setup/DRC; hold WS slightly negative |
| t5 | 130 × 130 | – | – | – | – | – | – | – | – | 30 | fail: GPL-0301 utilization 107 % at global placement |
| t6 | 125 × 125 | – | – | – | – | – | – | – | – | 23 | fail: MPL-0065 cells do not fit beside the SRAM |
| t7 | 120 × 120 | – | – | – | – | – | – | – | – | 24 | fail: MPL-0065 |

Power is the ORFS `report_power` estimate with default activity, indicative only.

## Second round (after stage 04 found metal6 obstructions in the t1 abstract)

The nangate45 platform `config.mk` hard-sets `MAX_ROUTING_LAYER = metal10` after the design
config, so t1–t9 actually global-routed up to metal10 (`5_1_grt.log`: "Max routing layer:
metal10"); the detailed router put 155 segments on metal6, and the abstract obstructed metal6.

| trial | die (µm) | routing cap | power pins | setup WNS (ns) | hold WS (ns) | routed DRC | wirelength (µm) | wall (s) | outcome |
|---|---|---|---|---|---|---|---|---|---|
| t8 | 140 | DETAILED_ROUTE_ARGS -top_routing_layer | metal5 | – | – | – | – | 82 | fail: DRT-0509 option deprecated |
| t8 (resumed) / t9 | 140 / 150 | PRE_DETAIL_ROUTE_TCL set_routing_layers | metal5 | +1.876 / +1.977 | | 0 | identical to t1/t2 | 117 / 97 | no effect: still 155 metal6 segments |
| t10 / t11 | 140 / 150 | `override` MAX_ROUTING_LAYER = metal5 | metal5 | – | – | – | – | 82 / 83 | fail: GRT-0116 congestion with 4 signal layers |
| **t12** | **140** | `override` MAX_ROUTING_LAYER = metal6 | **metal6** | **+1.875** | **+0.002** | **0** | 62,587 | 189 | **chosen** |
| t13 | 150 | same | metal6 | +1.979 | +0.001 | 0 | 65,051 | 156 | pass (larger) |

t12/t13 abstracts: OBS metal1–metal6 only, VDD/VSS pins on metal6 (`pe.lef`).
