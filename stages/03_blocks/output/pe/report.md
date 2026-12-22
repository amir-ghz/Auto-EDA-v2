# PE macro report (chosen trial t12)

Source of every number: `6_report.json`, `5_2_route.json`, `6_finish.rpt`, `5_route_drc.rpt`
(copied here from `work/orfs/pe_t12/`), and the abstract `pe.lef` / `pe_typ.lib`.

| item | value | source |
|---|---|---|
| macro outline | 140 × 140 µm = 19,600 µm² (45 nm) | pe.lef `SIZE 140 BY 140`; 6_report.json die area |
| core area | 18,258 µm² | 6_report.json `finish__design__core__area` |
| std-cell area | 12,034 µm² (5,899 cells incl. 1,087 flops, CTS and repair buffers) | `finish__design__instance__area__stdcell` |
| SRAM | 1 × fakeram45_256x16, 3,155 µm² | `finish__design__instance__area__macros` |
| setup WNS / TNS at 5.0 ns | +1.875 ns / 0 | `finish__timing__setup__ws`, `__tns` |
| hold worst slack | +0.0018 ns, 0 hold violations | `finish__timing__hold__ws`; 6_finish.rpt "hold violation count 0" |
| routed DRC | 0 | 5_2_route.json `detailedroute__route__drc_errors`; 5_route_drc.rpt empty |
| routing layers | metal2–metal6 (`override export MAX_ROUTING_LAYER`) | config.mk; 5_1_grt.log GRT-0021 |
| power pins | VDD/VSS straps on metal6 (20 µm pitch) | pe.lef, pdn.tcl |
| signal pins | 112 (pin_* bottom, pout_* top, GIN inputs left, clk/control/cfg right; metal3/metal4) | pe.lef |
| abstract | pe.lef (OBS metal1–metal6 over the full outline), pe_typ.lib (404 timing arcs), pe.gds | generate_abstract |
| macro pin timing | worst setup 1.158 ns (cfg_sh[1]); handshake pins < 0.6 ns; worst clk→out 0.664 ns (pout_data) | pe_typ.lib |
| power (indicative) | 4.29 mW at default activity | `finish__power__total` |

Done-when check:
- 0 routed DRC violations: met.
- WNS ≥ 0 at 5.0 ns: met (+1.875 ns).
- Abstract (LEF + liberty + GDS) generated: met.
- Outline fits the chip plan: 140 × 140 µm, smaller than the 150 × 140 µm planned in spec §7: met.
  168 PEs = 3.29 mm² of macro area.
