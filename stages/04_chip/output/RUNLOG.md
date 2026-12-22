# RUNLOG 04_chip

`time | event | detail`

2026-12-22T11:15:19-05:00 | stage_start | inputs: 03_blocks/output/pe (pe.lef, pe_typ.lib, pe.gds 140x140), 02_rtl/output/rtl, 01_spec physical plan
2026-12-22T11:19:57-05:00 | failure | floorplan PDN-0006: VDD on metal5 blocked by obstructions on metal6 for every pe instance; pe.lef has OBS metal1-metal6
2026-12-22T11:19:57-05:00 | decision | cause is in the PE: detailed_route got no layer cap from ORFS and routed 155 segments of signal nets on metal6 (6_final.def), so the abstract obstructs metal6; going back to stage 03
2026-12-22T11:28:36-05:00 | decision | chip pdn.tcl: PE macro grid now only connects metal6 (PE power pins) to the core metal7 straps
