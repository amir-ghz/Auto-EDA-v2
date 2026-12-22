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
