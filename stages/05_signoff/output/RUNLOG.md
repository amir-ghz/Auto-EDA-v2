# RUNLOG 05_signoff

`time | event | detail`

2026-12-22T12:15:14-05:00 | stage_start | inputs: 04_chip/output (final cE), 03_blocks/output/pe (t12), 02_rtl/output/verify.md + sim/regress_results.txt, 01_spec/output/targets.json
2026-12-22T12:18:12-05:00 | tool_run | signoff.tcl on chip cE and PE t12 (OpenROAD, 8 threads, 23 s / 5 s); render_gds.py on 6_final.gds (KLayout, 14 s); annotate_die.py -> die.png; make_metrics.py -> metrics.json
2026-12-22T12:18:12-05:00 | failure | final chip has 99 max-capacitance and 1 max-slew electrical violations (report_check_types): all on cfg_* broadcast buffers driving 14-19 PE pins (e.g. wire36073 -> cfg_f[0], 492.8 fF vs 242.3 fF limit); timing met but extrapolated
2026-12-22T12:32:41-05:00 | decision | residual DRVs (99 max-cap, 1 max-slew on cfg_* broadcast nets) reported as an open item; cF trial (resizer margins) did not fix them
2026-12-22T12:32:59-05:00 | tool_run | make_report.py -> report.md (every number read from metrics.json / 6_report.json / regress results / drv.txt)
2026-12-22T12:32:59-05:00 | decision | acceptance A1, A2a, A2b, A2c, A3a, A3b, A4 all met; open items: 99 max-cap + 1 max-slew DRV on cfg nets, LVS and KLayout DRC not run, typical corner only, power indicative (826 mW = 104.8 + 168 x 4.29)
2026-12-22T12:32:59-05:00 | stage_end | report.md, metrics.json, die.png, signoff/; final gate pre-approved by human (no wait)
2026-12-22T13:17:44-05:00 | fix | re-signed off on cG: signoff/chip.json (setup +2.2732, hold +0.0097), signoff/drv.txt (max_slew 0, max_cap 0 via sta counts), metrics.json, die.png, report.md regenerated
2026-12-22T13:17:44-05:00 | stage_end | all acceptance items met; electrical rules now clean; remaining not-checked items listed in report.md
2026-12-22T16:46:57-05:00 | fix | regenerated metrics.json and report.md with both published gate counts; build's 2,645k (all std cells incl. register spads) is compared with 1,852k; no measured value changed
