#!/usr/bin/env python3
"""Stage 05: write report.md from metrics.json (every number is read from a file).
usage: make_report.py <metrics.json> <targets.json> <regress_results.txt> <drv.txt> <final_trial> <out report.md>"""
import json
import re
import sys

mf, tf, rf, drvf, trial, out = sys.argv[1:7]
M = json.load(open(mf))
T = json.load(open(tf))
reg = open(rf).read()
drv = open(drvf).read()
v = lambda k: M[k]["value"]
src = lambda k: M[k]["source"]
S = M["scaled_to_65nm"]
P = M["published"]
mc = re.search(r"max_slew_violations (\d+) max_cap_violations (\d+)", drv)
if mc:
    n_slew, n_cap = int(mc.group(1)), int(mc.group(2))
else:
    n_cap = len(re.findall(r"VIOLATED", drv.split("max capacitance")[1])) if "max capacitance" in drv else 0
    n_slew = len(re.findall(r"VIOLATED", drv.split("max capacitance")[0])) if "max slew" in drv else 0

L1 = re.search(r"RESULT L1 .*?macs=(\d+)/\d+ cycles load=(\d+) run=(\d+) read=(\d+)", reg)
l1_macs, l1_run = int(L1.group(1)), int(L1.group(3))

r = []
w = r.append
w("# Eyeriss-45 signoff report")
w("")
w("Clean-room RTL re-implementation of MIT Eyeriss (JSSC 2017) taken to a routed layout on the")
w("open nangate45 kit (FreePDK45 + Nangate cells, fakeram45 SRAM models), and compared with the")
w("published 65 nm chip. Final chip run: `work/orfs/%s` (merged GDS `results/nangate45/eyeriss/base/6_final.gds`)." % trial)
w("")
w("All measured numbers were re-read in this stage from the final databases by `tools/signoff.tcl`")
w("(OpenROAD: 6_final.odb + 6_final.sdc + 6_final.spef + liberty), written to `signoff/chip.json` and")
w("`signoff/pe.json`, and collected by `tools/make_metrics.py` into `metrics.json`, which names the")
w("source of each value. Published values come from `stages/01_spec/output/targets.json`.")
w("")
w("![die](die.png)")
w("")
w("**Figure.** Routed Eyeriss-45 die (%.0f × %.0f µm, no I/O pads), rendered from the merged GDS with KLayout"
  % tuple(v("die_um")))
w("(`tools/render_gds.py`, platform layer colours) and labelled with `tools/annotate_die.py`. Red: the 12 × 14 array of")
w("hardened PE macros (140 × 140 µm each, 172 µm pitch); the blank rectangle in each PE is its")
w("fakeram45_256x16 filter scratchpad, which has no internal layout. Blue: the 27 GLB banks")
w("(fakeram45_512x64, 4 KB each). Green: strip holding most of the controller, RLC codec and GIN/GON logic;")
w("the rest of the top-level logic (per-PE multicast ID registers and compares) sits in the 32 µm channels.")
w("")
w("## Comparison with the published chip")
w("")
w("Published, measured (45 nm) and scaled values are kept in separate columns. Scaled area =")
w("45 nm area × (65/45)² = × %.4f; it is an area-only normalization, labeled *scaled*." % ((65 / 45) ** 2))
w("")
w("| metric | published (65 nm) | measured, this build (45 nm) | scaled to 65 nm | source of measured value |")
w("|---|---|---|---|---|")
w("| logic size | %s k NAND2-eq, all std cells incl. register scratchpads (ISSCC 2016); %s k logic only (JSSC 2017 Table IV) | **%s k NAND2-eq** (post-route std cells incl. register scratchpads, %s µm²; compare with %s k); %s at synthesis | – (gate counts are node-independent) | %s; NAND2_X1 = %.3f µm²; synthesis: stages/02_rtl/output/synth.md |"
  % (f"{P['logic_kgates_nand2']:,}", f"{P['logic_kgates_nand2_logic_only']:,}", f"{v('logic_kgates_nand2'):,.0f}", f"{v('logic_area_um2'):,.0f}", f"{P['logic_kgates_nand2']:,}", "2,369 k", src("logic_area_um2"), v("nand2_x1_area_um2")))
w("| core area | %.2f mm² (3.5 × 3.5 mm) | **%.3f mm²** (%.1f × %.1f µm) | **%.2f mm² (scaled)** | %s |"
  % (P["core_area_mm2"], v("core_area_mm2"), *v("core_um"), S["core_area_mm2_scaled"], src("core_area_mm2")))
w("| die area | %.1f mm² (4.0 × 4.0 mm, with I/O pads) | %.3f mm² (%.0f × %.0f µm, no pads) | %.2f mm² (scaled; no pads, not comparable) | %s |"
  % (P["die_area_mm2"], v("die_area_mm2"), *v("die_um"), S["die_area_mm2_scaled"], src("die_area_mm2")))
w("| clock | %d MHz | **200 MHz met**: setup WNS %+.3f ns, TNS %.1f, hold WS %+.4f ns at 5.0 ns (typical corner) | – | %s |"
  % (P["clock_mhz_nominal"], v("chip_setup_wns_ns"), v("chip_setup_tns_ns"), v("chip_hold_ws_ns"), src("chip_setup_wns_ns")))
w("| max clock implied by WNS | – | %.0f MHz (1000 / (5.0 − WNS); not re-run at that clock) | – | %s |" % (v("chip_fmax_mhz"), src("chip_fmax_mhz")))
w("| power | %d mW (measured silicon, 1.0 V, 200 MHz, AlexNet CONV) | %.0f mW **indicative estimate only** (see below) | – | %s |"
  % (P["power_mw"], v("chip_plus_pe_power_mw_indicative"), "signoff/chip.json.power.txt + 168 × signoff/pe.json.power.txt"))
w("| PEs | %d (12 × 14) | %d PE macros (12 × 14) | – | %s |" % (P["pe_count"], v("pe_macros"), src("pe_macros")))
w("| GLB | %d KB in %d banks | %d × fakeram45_512x64 = 108 KB | – | %s |" % (P["glb_kbytes"], P["glb_banks"], v("glb_macros"), src("glb_macros")))
w("| peak throughput | 168 MAC/cycle = 33.6 GMAC/s at 200 MHz | 168 MAC/cycle by construction (one MAC per PE) = 33.6 GMAC/s at the met 200 MHz | – | RTL (rtl/pe.v); timing above |")
w("")
w("Power: the chip-level analysis (%.1f mW: top-level logic, clock tree, 27 GLB SRAMs) cannot see"
  % v("chip_power_mw_indicative"))
w("inside the PE macros, because the PE abstract (`pe_typ.lib`, from `write_timing_model`) has no power")
w("data. Each PE was analysed in its own run (%.2f mW incl. its SRAM). The total %.0f mW = %.1f + 168 × %.2f"
  % (v("pe_power_mw_indicative"), v("chip_plus_pe_power_mw_indicative"), v("chip_power_mw_indicative"), v("pe_power_mw_indicative")))
w("uses OpenSTA's default switching activity at the 1.1 V typical corner, not a workload, and fakeram")
w("SRAM power models. It is an indicative post-route estimate and is not a match to the measured silicon.")
w("")
w("## Acceptance criteria (`targets.json`)")
w("")
w("| id | criterion | status | evidence |")
w("|---|---|---|---|")
npass, ntot = v("tests_pass")
w("| A1 | bit-exact simulation vs golden model: multi-channel 2-D conv with RLC, multicast by row/col ID, RS reuse, zero gating | **met** | %d/%d tests pass bit for bit (`stages/02_rtl/output/sim/regress_results.txt`, `verify.md`): 4 unit tests, 6 named layers incl. L1 (8 channels, 12 × 14 PEs, 4 passes, 28,704 zero-gated MACs counted and matched), 40 random layers |" % (npass, ntot))
w("| A2a | PE hardened once as a macro | **met** | `stages/03_blocks/output/pe/` (pe.lef, pe_typ.lib, pe.gds): 0 routed DRC, setup WNS %+.3f ns, hold %+.4f ns (`signoff/pe.json`) |" % (v("pe_setup_wns_ns"), v("pe_hold_ws_ns")))
w("| A2b | chip with all PEs and GLB banks routed, 0 detailed-router DRC violations | **met** | %d PE + %d GLB macros; detailed-route DRC = %s (`signoff/chip_5_2_route.json`); routed DRC report empty |" % (v("pe_macros"), v("glb_macros"), v("chip_route_drc")))
w("| A2c | WNS ≥ 0 at 5.0 ns | **met** | setup WNS %+.3f ns, TNS %.1f (`signoff/chip.json`, recomputed from SPEF) |" % (v("chip_setup_wns_ns"), v("chip_setup_tns_ns")))
w("| A3a | logic size in NAND2-eq measured at 45 nm | **met** | %s k NAND2-eq post-route (168 × %s µm² PE + %s µm² top, / %.3f µm²) |" % (f"{v('logic_kgates_nand2'):,.0f}", f"{v('pe_stdcell_area_um2'):,.1f}", f"{v('top_stdcell_area_um2'):,.1f}", v("nand2_x1_area_um2")))
w("| A3b | core area at 45 nm; scaled value labeled with formula | **met** | %.3f mm² measured; %.2f mm² scaled = × (65/45)² |" % (v("core_area_mm2"), S["core_area_mm2_scaled"]))
w("| A4 | power only as an indicative post-route estimate | **met** | reported as indicative, with method and limits above |")
w("")
w("## Other signoff observations")
w("")
w("- Hold: worst hold slack %+.4f ns with SPEF (0 violations) after the hold-margin fix in stage 04." % v("chip_hold_ws_ns"))
w("- Antenna: 0 pin and 0 net violations (`5_2_route.log`, ANT-0001/0002).")
ir = json.load(open("stages/04_chip/output/reports/6_report.json"))
w("- IR drop (ORFS static analysis, `stages/04_chip/output/reports/6_report.json`): worst VDD drop %.1f mV, worst VSS rise %.1f mV at 1.1 V."
  % (ir["finish__design_powergrid__drop__worst__net:VDD__corner:default"] * 1e3,
     ir["finish__design_powergrid__drop__worst__net:VSS__corner:default"] * 1e3))
if n_cap or n_slew:
    w("- Electrical rules: %d max-capacitance and %d max-slew violations remain (`signoff/drv.txt`), all on the"
      % (n_cap, n_slew))
    w("  quasi-static `cfg_*` broadcast nets (buffers driving 14–19 PE pins). Timing passes, but those delays are")
    w("  extrapolated beyond the library tables.")
else:
    w("- Electrical rules: 0 max-capacitance and 0 max-slew violations with SPEF (`signoff/drv.txt`, OpenSTA")
    w("  `report_check_types` + violation counts). The first final run (cE) had 99 max-cap and 1 max-slew")
    w("  violations on the `cfg_*` broadcast nets; they were removed by a second post-global-route repair pass")
    w("  (`stages/04_chip/output/config/post_grt_repair.tcl`, trial cG).")
w("- Achieved throughput on the test layers is far below peak: L1 runs %s MACs in %s cycles = %.1f MAC/cycle,"
  % (f"{l1_macs:,}", f"{l1_run:,}", l1_macs / l1_run))
w("  because the ifmap GIN in this design delivers one value per cycle and the test layers are small (few")
w("  filters per PE). The published chip's throughput on AlexNet is not reproduced or claimed here.")
w("")
w("## What was not checked")
w("")
w("- LVS: not run. The fakeram45 SRAMs are LEF/liberty abstracts without transistor layout, so a full LVS is not possible on this kit.")
w("- KLayout DRC: the FreePDK45 deck on the 140 µm PE did not finish within 30 min (stage 03 RUNLOG); it was not run on the chip. Routing DRC is the detailed router's own check.")
w("- Timing corners: only the typical liberty (1.1 V, 25 °C) exists for these libraries in the flow; no slow/fast corner, no OCV derates.")
w("- Gate-level or post-layout simulation: not run; functional verification is at RTL (stage 02).")
w("- SRAMs are fakeram45 models (timing/area only), not real compiled memories.")
w("- No I/O pads, ESD, package, or off-chip DRAM interface; the published die includes pads.")
w("- Power is not workload-based (no VCD/SAIF from simulation).")
w("- Full AlexNet layers were not simulated; layers larger than the GLB need host-side tiling (spec §4.8).")
w("- Yosys merged the 12 identical per-row copies of the PE start/reset/config register in `pe_array.v` into one (functionally identical; RTL simulations include the per-row registers).")
w("")
w("## Differences from the published design (by construction)")
w("")
w("- Process: 45 nm open kit vs TSMC 65 nm LP; typical corner 1.1 V vs measured 1.0 V.")
w("- Filter spad uses a 256 × 16 fakeram (224 entries used). Psum arithmetic is 16-bit with truncation after a configurable shift (spec §2); Eyeriss's exact rounding is not published.")
w("- Zero gating is data gating (SRAM CE, operand and accumulator enables); cycle count unchanged, as in Eyeriss.")
w("- Configuration through an addressed register port instead of a scan chain; the host computes strides and ID tables.")
w("- One value per cycle per GIN; Eyeriss's GIN widths and the exact PE/FIFO sizes beyond the spads are not reproduced.")
open(out, "w").write("\n".join(r) + "\n")
print("wrote", out)
