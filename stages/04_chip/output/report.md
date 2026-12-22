# Stage 04 report: Eyeriss-45 chip (final trial cG)

Merged GDS: `work/orfs/chip_cG/results/nangate45/eyeriss/base/6_final.gds` (103 MB, kept in
`work/`). Reports copied to `reports/` (6_finish.rpt, 5_route_drc.rpt, stage JSONs, synth_stat.txt).

| item | value | source |
|---|---|---|
| die | 2480 × 2480 µm = 6.150 mm² (45 nm, no I/O pads) | reports/6_report.json `finish__design__die__area` |
| core | 6.047 mm² | `finish__design__core__area` |
| macros | 168 pe + 27 fakeram45_512x64 = 195 | reports/macro_place_check.txt; 6_report.json macro count |
| std-cell area (top level, incl. taps, excl. fill) | 114,334 µm² | `finish__design__instance__area__stdcell` |
| setup WNS / TNS at 5.0 ns | +2.273 ns / 0 | `finish__timing__setup__ws`, `__tns` |
| hold worst slack | +0.0097 ns, 0 hold violations | `finish__timing__hold__ws`; 6_finish.rpt |
| detailed-route DRC | 0 | reports/5_2_route.json `detailedroute__route__drc_errors`; 5_route_drc.rpt empty |
| routed wirelength | 6.41 m | `detailedroute__route__wirelength` |
| electrical rules | max cap 0, max slew 0 violations | `finish__timing__drv__max_cap`, `__max_slew` |
| power (indicative) | 105.8 mW, default activity (PE internals excluded, see stage 05) | `finish__power__total` |

Floorplan: 12 × 14 PE macros on a 172 µm pitch (32 µm channels), PE row 0 at the bottom, PEs
mirrored (MX) so the psum chain runs between facing edges; GLB banks in two rows of 14/13 at the
bottom; controller strip between. PDN: metal1 rails, metal4 (20 µm) and metal7 (30 µm) straps;
the metal7 straps feed each PE through its metal6 power pins; GLB banks get metal5/metal6 straps.

Electrical fix (after stage 05 found 99 max-cap DRVs on cE): `config/post_grt_repair.tcl`, run as
POST_GLOBAL_ROUTE_TCL, adds a second repair_design pass (max wire 400 µm, cap margin 40 %, slew margin
20 %), hold repair, legalization and incremental global routing.

Done-when: all macros placed (195) — met; detailed route 0 DRC — met; WNS ≥ 0 at 5.0 ns — met
(+2.273 ns); electrical rules clean; merged GDS in `work/` — met.
