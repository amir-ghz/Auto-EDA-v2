# Stage 04 report: Eyeriss-45 chip (final trial cE)

Merged GDS: `work/orfs/chip_cE/results/nangate45/eyeriss/base/6_final.gds` (103 MB, kept in
`work/`). Reports copied to `reports/` (6_finish.rpt, 5_route_drc.rpt, stage JSONs, synth_stat.txt).

| item | value | source |
|---|---|---|
| die | 2480 × 2480 µm = 6.150 mm² (45 nm, no I/O pads) | reports/6_report.json `finish__design__die__area` |
| core | 6.047 mm² | `finish__design__core__area` |
| macros | 168 pe + 27 fakeram45_512x64 = 195 | reports/macro_place_check.txt; 6_report.json macro count |
| std-cell area (top level, incl. taps, excl. fill) | 100,405 µm² | `finish__design__instance__area__stdcell` |
| setup WNS / TNS at 5.0 ns | +2.264 ns / 0 | `finish__timing__setup__ws`, `__tns` |
| hold worst slack | +0.0097 ns, 0 hold violations | `finish__timing__hold__ws`; 6_finish.rpt |
| detailed-route DRC | 0 | reports/5_2_route.json `detailedroute__route__drc_errors`; 5_route_drc.rpt empty |
| routed wirelength | 6.36 m | `detailedroute__route__wirelength` |
| power (indicative) | 104.8 mW, default activity | `finish__power__total` |

Floorplan: 12 × 14 PE macros on a 172 µm pitch (32 µm channels), PE row 0 at the bottom, PEs
mirrored (MX) so the psum chain runs between facing edges; GLB banks in two rows of 14/13 at the
bottom; controller strip between. PDN: metal1 rails, metal4 (20 µm) and metal7 (30 µm) straps;
the metal7 straps feed each PE through its metal6 power pins; GLB banks get metal5/metal6 straps.

Done-when: all macros placed (195) — met; detailed route 0 DRC — met; WNS ≥ 0 at 5.0 ns — met
(+2.264 ns); merged GDS in `work/` — met.
