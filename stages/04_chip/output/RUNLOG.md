# RUNLOG 04_chip

`time | event | detail`

2026-12-22T11:15:19-05:00 | stage_start | inputs: 03_blocks/output/pe (pe.lef, pe_typ.lib, pe.gds 140x140), 02_rtl/output/rtl, 01_spec physical plan
2026-12-22T11:19:57-05:00 | failure | floorplan PDN-0006: VDD on metal5 blocked by obstructions on metal6 for every pe instance; pe.lef has OBS metal1-metal6
2026-12-22T11:19:57-05:00 | decision | cause is in the PE: detailed_route got no layer cap from ORFS and routed 155 segments of signal nets on metal6 (6_final.def), so the abstract obstructs metal6; going back to stage 03
2026-12-22T11:28:36-05:00 | decision | chip pdn.tcl: PE macro grid now only connects metal6 (PE power pins) to the core metal7 straps
2026-12-22T11:34:07-05:00 | tool_run | floorplan check chip_fp2 (pitch 172, die 2480): tools/orfs.sh floorplan, work/orfs/chip_fp2, 32 cores, target=floorplan rc=0 wall_s=100
2026-12-22T11:34:19-05:00 | tool_run | placement-fit check: chip_fp2 continues to place (16 cores), pid 
2026-12-22T11:34:20-05:00 | tool_run | chip trial cA: pitch 172, die 2480x2480, PLACE_DENSITY 0.35; tools/orfs.sh finish; /home/user/amir/Auto-EDA-v2/work/orfs/chip_cA; 32 cores; pid ; log /home/user/amir/Auto-EDA-v2/work/orfs/chip_cA/make_finish.log
2026-12-22T11:34:21-05:00 | tool_run | chip trial cB: pitch 172, die 2480x2480, PLACE_DENSITY 0.55; tools/orfs.sh finish; /home/user/amir/Auto-EDA-v2/work/orfs/chip_cB; 32 cores; pid ; log /home/user/amir/Auto-EDA-v2/work/orfs/chip_cB/make_finish.log
2026-12-22T11:34:22-05:00 | tool_run | chip trial cC: pitch 180, die 2600x2600, PLACE_DENSITY 0.35; tools/orfs.sh finish; /home/user/amir/Auto-EDA-v2/work/orfs/chip_cC; 32 cores; pid ; log /home/user/amir/Auto-EDA-v2/work/orfs/chip_cC/make_finish.log
2026-12-22T11:34:31-05:00 | decision | correction: PIDs (orfs.sh) chip_fp2=3160859 
2026-12-22T11:34:40-05:00 | failure | trials cA/cB/cC exited at once (runs.txt target=CHIP_PITCH...): launch line lost $C (backgrounded && chain); relaunching
2026-12-22T11:34:45-05:00 | tool_run | relaunched cA (pitch 172, die 2480, dens 0.35), cB (172, 2480, 0.55), cC (180, 2600, 0.35): tools/orfs.sh finish, 32 cores each, logs work/orfs/chip_<t>/make_finish.log; PIDs /home/user/amir/Auto-EDA-v2/stages/04_chip/output/config/config.mk=3160859 /home/user/amir/Auto-EDA-v2/stages/04_chip/output/config/config.mk=3162099 /home/user/amir/Auto-EDA-v2/stages/04_chip/output/config/config.mk=3162102 /home/user/amir/Auto-EDA-v2/stages/04_chip/output/config/config.mk=3162105 
2026-12-22T11:34:48-05:00 | decision | correction: PID map (orfs.sh pid workdir): 3160859 /home/user/amir/Auto-EDA-v2/stages/04_chip/output/config/config.mk;3162099 /home/user/amir/Auto-EDA-v2/stages/04_chip/output/config/config.mk;3162102 /home/user/amir/Auto-EDA-v2/stages/04_chip/output/config/config.mk;3162105 /home/user/amir/Auto-EDA-v2/stages/04_chip/output/config/config.mk;
2026-12-22T11:34:51-05:00 | decision | correction: PID map 3160859->/home/user/amir/Auto-EDA-v2/stages/04_chip/output/config/config.mk 3162099->/home/user/amir/Auto-EDA-v2/stages/04_chip/output/config/config.mk 3162102->/home/user/amir/Auto-EDA-v2/stages/04_chip/output/config/config.mk 3162105->/home/user/amir/Auto-EDA-v2/stages/04_chip/output/config/config.mk 
2026-12-22T11:34:53-05:00 | decision | PID map (orfs.sh): 3160859->chip_fp2 3162099->chip_cA 3162102->chip_cB 3162105->chip_cC 
2026-12-22T11:46:08-05:00 | tool_run | placement-fit check chip_fp2 (pitch 172, die 2480, dens 0.35): place rc=0, 686 s wall, 16 cores; all 195 macros fixed, std cells legalized
2026-12-22T11:46:24-05:00 | decision | stopped duplicate trial cA (session 3162099, checked with ps: only chip_cA processes) because chip_fp2 has identical settings (pitch 172, die 2480, dens 0.35) and is ~5 min ahead; fp2 continues as trial cA'
2026-12-22T11:46:27-05:00 | tool_run | chip_fp2 (=cA') continues: tools/orfs.sh finish, 32 cores, pid 3280683, log /home/user/amir/Auto-EDA-v2/work/orfs/chip_fp2/make_finish.log
2026-12-22T12:01:27-05:00 | tool_run | chip_fp2 (cA') finish rc=0, 680 s wall (place->GDS), 32 cores: routed DRC 0, setup WS +2.283 ns, hold WS -0.020 ns (11 hold violations at PE macro inputs), merged GDS work/orfs/chip_fp2/results/nangate45/eyeriss/base/6_final.gds
2026-12-22T12:01:27-05:00 | failure | cA': 11 hold violations after final SPEF (worst -0.020 ns, e.g. u_gin_i X-bus FIFO -> PE(6,6) input; PE model hold 0.14 ns); CTS/GRT hold repair ran with 0 margin on estimated parasitics
2026-12-22T12:01:27-05:00 | fix | config.mk HOLD_SLACK_MARGIN=0.1 ns; trial cD = cA' placement (copied, timestamps kept) rerun from CTS
2026-12-22T12:01:32-05:00 | tool_run | trial cD (pitch 172, die 2480, dens 0.35, hold margin 0.1) from CTS: tools/orfs.sh finish, work/orfs/chip_cD, 32 cores, pid 3431523
2026-12-22T12:02:38-05:00 | failure | cD: CTS hold repair with HOLD_SLACK_MARGIN 0.1 inserted 19,220 buffers then RSZ-0060 max buffer count reached (45 s)
2026-12-22T12:02:38-05:00 | fix | HOLD_SLACK_MARGIN 0.04 ns (2x the -0.020 ns miss); trial cE from cA' placement
2026-12-22T12:02:43-05:00 | tool_run | trial cE (cA' placement, hold margin 0.04) from CTS: tools/orfs.sh finish, work/orfs/chip_cE, 32 cores, pid 3450561
2026-12-22T12:02:43-05:00 | tool_run | trial cC (pitch 180, die 2600, dens 0.35, hold margin 0) finish rc=0, 1662 s wall, 32 cores: {"die_um2":6760000.0,"core_um2":6652840.0,"stdcell_um2":95913.2,"macro_um2":3759940.0,"macros":195,"util":0.57958,"setup_ws_ns":2.14661,"setup_tns_ns":0,"hold_ws_ns":-0.00363554,"route_drc":0,"route_wl_um":6503717,"power_w":0.104289}
2026-12-22T12:14:40-05:00 | tool_run | trial cB (pitch 172, die 2480, dens 0.55, hold margin 0) finish rc=0, 1726 s wall, 32 cores: DRC 0, setup WS +2.125 ns, hold WS -0.0066 ns (3 hold violations)
2026-12-22T12:14:40-05:00 | tool_run | trial cE (cA' placement + HOLD_SLACK_MARGIN 0.04) finish rc=0, 703 s wall (CTS->GDS), 32 cores: DRC 0, setup WS +2.264 ns, hold WS +0.0097 ns, 0 violations, 6,365 hold buffers
2026-12-22T12:14:40-05:00 | decision | final chip = cE: all criteria met; config.mk defaults (pitch 172, die 2480, dens 0.35, hold margin 0.04) reproduce it
2026-12-22T12:15:01-05:00 | stage_end | final cE: 195 macros, DRC 0, setup +2.264 ns, hold +0.0097 ns, GDS in work/orfs/chip_cE; trials.md, report.md, reports/; gate pre-approved by human (no wait)
2026-12-22T12:18:12-05:00 | human | none; revisit from stage 05 to remove max-cap/max-slew DRVs on cfg broadcast nets
2026-12-22T12:18:12-05:00 | decision | trial cF: cA' global placement (results up to 3_3_place_gp copied), CAP_MARGIN=25 SLEW_MARGIN=25 (resizer over-fix), HOLD_SLACK_MARGIN 0.04; rerun from 3_4 resize
2026-12-22T12:18:18-05:00 | tool_run | trial cF from 3_4: tools/orfs.sh finish CAP_MARGIN=25 SLEW_MARGIN=25, work/orfs/chip_cF, 32 cores, pid 3569840
2026-12-22T12:32:41-05:00 | tool_run | trial cF (from 3_4, CAP_MARGIN 25, SLEW_MARGIN 25, hold margin 0.04) finish rc=0, 824 s wall, 32 cores: DRC 0, setup +2.295 ns, hold +0.027 ns, max_cap DRV 129, max_slew 1 (worse than cE: 99/1)
2026-12-22T12:32:41-05:00 | decision | keep cE as final: cF did not remove the cfg-net max-cap DRVs (GRT repair leaves 28, detailed-route SPEF raises to 99-129); a post-route ECO is outside the ORFS flow; residual DRVs reported in stage 05
2026-12-22T12:55:39-05:00 | human | asked: fix the max-cap violations on the cfg broadcast nets; then say when to compare with the user's previous designs once all is finalized
2026-12-22T12:57:49-05:00 | decision | diagnosis: violating cfg nets (e.g. net36073, 20 pins) are created by ORFS's post-GRT repair_design and already exceed 242 fF under its own estimate (359 fF); detailed-route SPEF adds ~35% (493 fF). Fix attempt: extra repair_design pass in POST_GLOBAL_ROUTE_TCL with -max_wire_length and -cap_margin, then hold repair, DPL, incremental GRT
2026-12-22T12:57:53-05:00 | tool_run | trial cG (cE post-CTS state + post_grt_repair max_wire_length 400, cap_margin 40, slew_margin 20): tools/orfs.sh finish, work/orfs/chip_cG, 32 cores, pid 3874959
2026-12-22T12:57:57-05:00 | tool_run | trial cH (cE post-CTS state + post_grt_repair max_wire_length 250, cap_margin 40, slew_margin 20): tools/orfs.sh finish, work/orfs/chip_cH, 32 cores, pid 3879080
2026-12-22T12:58:01-05:00 | tool_run | trial cI (cE post-CTS state + post_grt_repair max_wire_length 300, cap_margin 50, slew_margin 30): tools/orfs.sh finish, work/orfs/chip_cI, 32 cores, pid 3882953
2026-12-22T13:13:27-05:00 | tool_run | trial cG (max_wire_length 400, cap_margin 40, slew_margin 20) finish rc=0, 912 s wall (GRT->GDS), 32 cores: DRC 0, setup +2.273 ns, hold +0.0097 ns, max_cap 0, max_slew 0 (6_report.json); 7,566 extra buffers
2026-12-22T13:13:27-05:00 | decision | adopt cG; post_grt_repair.tcl (400 um / 40 % / 20 %) added to config.mk as POST_GLOBAL_ROUTE_TCL
2026-12-22T13:17:44-05:00 | tool_run | trials cH (250 um/40/20) and cI (300 um/50/30): finish rc=0, 1123 s / 1167 s, 32 cores each; both DRC 0, timing met, max_cap 0, max_slew 0, but 17,166 / 14,787 repair buffers vs cG 7,566
2026-12-22T13:17:44-05:00 | stage_end | revisit done: final chip = cG (work/orfs/chip_cG), 0 DRC, setup +2.273 ns, hold +0.0097 ns, 0 max-cap, 0 max-slew; reports/ refreshed
2026-12-22T16:46:57-05:00 | decision | removed stray 32/ folder at workspace root (empty logs from the 11:34 launch typo)
