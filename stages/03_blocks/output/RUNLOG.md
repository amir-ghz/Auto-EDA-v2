# RUNLOG 03_blocks

`time | event | detail`

2026-12-22T11:04:42-05:00 | stage_start | inputs: 02_rtl/output/rtl (pe.v, eyr_fifo.v), 01_spec physical plan
2026-12-22T11:06:36-05:00 | tool_run | PE trial t1 die 140x140 um, PLACE_DENSITY 0.60, 5.0 ns; tools/orfs.sh generate_abstract; work dir /home/user/amir/Auto-EDA-v2/work/orfs/pe_t1; 16 cores; pid 2962672; log /home/user/amir/Auto-EDA-v2/work/orfs/pe_t1/make_generate_abstract.log
2026-12-22T11:06:36-05:00 | tool_run | PE trial t2 die 150x150 um, PLACE_DENSITY 0.60, 5.0 ns; tools/orfs.sh generate_abstract; work dir /home/user/amir/Auto-EDA-v2/work/orfs/pe_t2; 16 cores; pid 2962682; log /home/user/amir/Auto-EDA-v2/work/orfs/pe_t2/make_generate_abstract.log
2026-12-22T11:06:36-05:00 | tool_run | PE trial t3 die 160x160 um, PLACE_DENSITY 0.60, 5.0 ns; tools/orfs.sh generate_abstract; work dir /home/user/amir/Auto-EDA-v2/work/orfs/pe_t3; 16 cores; pid 2962697; log /home/user/amir/Auto-EDA-v2/work/orfs/pe_t3/make_generate_abstract.log
2026-12-22T11:06:36-05:00 | tool_run | PE trial t4 die 175x175 um, PLACE_DENSITY 0.60, 5.0 ns; tools/orfs.sh generate_abstract; work dir /home/user/amir/Auto-EDA-v2/work/orfs/pe_t4; 16 cores; pid 2962716; log /home/user/amir/Auto-EDA-v2/work/orfs/pe_t4/make_generate_abstract.log
2026-12-22T11:07:53-05:00 | decision | correction: actual orfs.sh PIDs are t1 2962674, t2 2962684, t3 2962699, t4 2962718 (earlier lines logged the setsid parent)
2026-12-22T11:11:06-05:00 | failure | all 4 PE trials routed (138-173 s) but stopped at 6_report: GUI-0077 cannot create /run/user/1008 (read-only container)
2026-12-22T11:11:06-05:00 | fix | tools/orfs.sh exports XDG_RUNTIME_DIR=<work>/xdg into the container; lesson added; resuming each trial at 6_report
2026-12-22T11:12:26-05:00 | decision | pe_array row registers added in 02_rtl (PE macro RTL unchanged); regression re-passed 50/50
2026-12-22T11:12:38-05:00 | tool_run | PE trial t5 die 130x130 um, density 0.60; generate_abstract; /home/user/amir/Auto-EDA-v2/work/orfs/pe_t5; 16 cores; pid 3008376
2026-12-22T11:12:39-05:00 | tool_run | PE trial t6 die 125x125 um, density 0.60; generate_abstract; /home/user/amir/Auto-EDA-v2/work/orfs/pe_t6; 16 cores; pid 3008458
2026-12-22T11:12:40-05:00 | tool_run | PE trial t7 die 120x120 um, density 0.60; generate_abstract; /home/user/amir/Auto-EDA-v2/work/orfs/pe_t7; 16 cores; pid 3008659
2026-12-22T11:14:09-05:00 | failure | t5 130x130: GPL-0301 utilization 107%; t6 125x125, t7 120x120: MPL-0065 cells do not fit beside SRAM (expected lower bound)
2026-12-22T11:14:09-05:00 | decision | chose t1 140x140 um: smallest outline with 0 DRC, setup WNS +1.876 ns, hold WS +0.002 ns; t3/t4 had small negative hold WS
2026-12-22T11:14:09-05:00 | stage_end | pe.lef, pe_typ.lib, pe.gds + report.md, trials.md in output/pe; gate pre-approved by human (no wait)
2026-12-22T11:19:57-05:00 | human | none; revisit triggered by stage 04 PDN-0006
2026-12-22T11:19:58-05:00 | failure | stage 04 found pe.lef OBS on metal6: detailed_route used metal6 (e.g. net _03533_) although MAX_ROUTING_LAYER=metal5; ORFS passes no -top_routing_layer
2026-12-22T11:19:58-05:00 | fix | config.mk: DETAILED_ROUTE_ARGS adds -bottom_routing_layer metal2 -top_routing_layer metal5; re-running PE at 140 (t8) and 150 (t9)
2026-12-22T11:19:59-05:00 | tool_run | PE trial t8 die 140x140, DRT capped at metal5; generate_abstract; /home/user/amir/Auto-EDA-v2/work/orfs/pe_t8; 16 cores; pid 3062956
2026-12-22T11:20:00-05:00 | tool_run | PE trial t9 die 150x150, DRT capped at metal5; generate_abstract; /home/user/amir/Auto-EDA-v2/work/orfs/pe_t9; 16 cores; pid 3063039
2026-12-22T11:21:54-05:00 | failure | t8/t9 stopped at 5_2_route: DRT-0509 -bottom_routing_layer is deprecated, use set_routing_layers
2026-12-22T11:21:54-05:00 | fix | replaced DETAILED_ROUTE_ARGS with PRE_DETAIL_ROUTE_TCL=pre_detail_route.tcl calling set_routing_layers (metal2-metal5 signal, metal4-metal5 clock); resuming t8/t9 from 5_2_route
2026-12-22T11:24:41-05:00 | failure | PRE_DETAIL_ROUTE_TCL had no effect (t8 identical to t1); 5_1_grt.log shows 'Max routing layer: metal10': platform config.mk hard-sets MAX_ROUTING_LAYER after the design config
2026-12-22T11:24:41-05:00 | fix | config.mk: 'override export MAX_ROUTING_LAYER = metal5'; removed pre_detail_route.tcl; rerunning t10 (140) and t11 (150) from scratch
2026-12-22T11:24:42-05:00 | tool_run | PE trial t10 die 140x140, routing metal2-metal5 enforced; generate_abstract; /home/user/amir/Auto-EDA-v2/work/orfs/pe_t10; 16 cores; pid 3097321
2026-12-22T11:24:43-05:00 | tool_run | PE trial t11 die 150x150, routing metal2-metal5 enforced; generate_abstract; /home/user/amir/Auto-EDA-v2/work/orfs/pe_t11; 16 cores; pid 3097406
2026-12-22T11:28:34-05:00 | failure | t10 (140) and t11 (150) with routing metal2-metal5 enforced: GRT-0116 global routing congestion (98 congested edges, mostly metal2)
2026-12-22T11:28:34-05:00 | decision | layer partition changed: PE routes metal2-metal6, power pins = metal6 straps (pdn.tcl adds metal5 H + metal6 V straps); chip ties PE metal6 to its metal7 grid and routes over PEs on metal7-metal10
2026-12-22T11:28:35-05:00 | tool_run | PE trial t12 die 140x140, routing metal2-metal6, power pins metal6; generate_abstract; /home/user/amir/Auto-EDA-v2/work/orfs/pe_t12; 16 cores; pid 3115254
2026-12-22T11:28:36-05:00 | tool_run | PE trial t13 die 150x150, routing metal2-metal6, power pins metal6; generate_abstract; /home/user/amir/Auto-EDA-v2/work/orfs/pe_t13; 16 cores; pid 3115343
2026-12-22T11:32:21-05:00 | decision | chose t12 140x140 (metal2-metal6, power pins metal6): 0 DRC, WNS +1.875 ns, hold +0.0018 ns; output/pe replaced with t12 abstract
2026-12-22T11:32:21-05:00 | stage_end | revisit done; output/pe = t12 (pe.lef OBS metal1-6, pins metal6)
2026-12-22T12:12:29-05:00 | tool_run | extra check: ORFS 'make drc' (KLayout FreePDK45.lydrc) on PE t12, 8 cores requested, single-threaded deck; killed by my 1800 s timeout before finishing (no 6_drc.lyrdb). Not an acceptance item; reported as not checked in stage 05
2026-12-22T12:33:24-05:00 | decision | stopped orphaned KLayout DRC process pid 3205758 (checked with ps; child of the timed-out make drc run, still single-threaded on PE GDS after 57 min)
2026-12-22T12:33:35-05:00 | decision | pid 3205758 ignored SIGTERM; stopped with SIGKILL (same explicit PID)
