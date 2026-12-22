#!/usr/bin/env python3
"""Stage 05: build metrics.json from independent signoff measurements.

usage: make_metrics.py <chip_signoff.json> <pe_signoff.json> <chip_route.json> <pe_route.json>
                       <targets.json> <regress_results.txt> <out metrics.json>
Every value carries the file it came from. Scaled values use (65/45)^2 and are labeled.
"""
import json
import re
import sys

chip_f, pe_f, chip_rt_f, pe_rt_f, tgt_f, reg_f, out_f = sys.argv[1:8]
chip, pe = json.load(open(chip_f)), json.load(open(pe_f))
chip_rt, pe_rt = json.load(open(chip_rt_f)), json.load(open(pe_rt_f))
tgt = json.load(open(tgt_f))
pub = tgt["published"]
S = (65.0 / 45.0) ** 2
nand2 = chip["nand2_x1_area_um2"]

def m(value, src, unit=""):
    return {"value": value, "unit": unit, "source": src}

pe_std = pe["stdcell_area_um2"]          # logic std cells (no tap, no fill)
top_std = chip["stdcell_area_um2"]
taps = n_pe_tmp = None
n_pe = chip["pe_macros"]
logic_um2 = n_pe * pe_std + top_std
tap_um2 = n_pe * pe["tap_area_um2"] + chip["tap_area_um2"]
reg = open(reg_f).read()
n_tests = len(re.findall(r"^RESULT", reg, re.M))
n_pass = len(re.findall(r"PASS\s*$", reg, re.M))

M = {
    "die_area_mm2": m(chip["die_um2"] / 1e6, chip_f, "mm2 (45 nm, no I/O pads)"),
    "die_um": m(chip["die_um"], chip_f, "um"),
    "core_area_mm2": m(chip["core_um2"] / 1e6, chip_f, "mm2 (45 nm)"),
    "core_um": m(chip["core_um"], chip_f, "um"),
    "pe_macros": m(n_pe, chip_f),
    "glb_macros": m(chip["glb_macros"], chip_f),
    "pe_outline_um": m(pe["die_um"], pe_f, "um"),
    "pe_stdcell_area_um2": m(pe_std, pe_f + " (post-route std cells incl. buffers; no tap, no fill)", "um2"),
    "top_stdcell_area_um2": m(top_std, chip_f + " (post-route std cells outside PEs incl. CTS/hold buffers; no tap, no fill)", "um2"),
    "tap_area_um2": m(tap_um2, "168 x pe tap + chip tap (physical-only, not counted as logic)", "um2"),
    "logic_area_um2": m(logic_um2, "168 x pe + top", "um2 (45 nm)"),
    "nand2_x1_area_um2": m(nand2, chip_f + " (NAND2_X1 master)", "um2"),
    "logic_kgates_nand2": m(logic_um2 / nand2 / 1000.0, "logic_area / NAND2_X1 area", "k NAND2-eq"),
    "chip_setup_wns_ns": m(chip["setup_wns_ns"], chip_f, "ns at 5.0 ns clock"),
    "chip_setup_tns_ns": m(chip["setup_tns_ns"], chip_f, "ns"),
    "chip_hold_ws_ns": m(chip["hold_ws_ns"], chip_f, "ns"),
    "chip_fmax_mhz": m(chip["fmax_mhz_from_wns"], chip_f + " (1000 / (5.0 - WNS))", "MHz"),
    "pe_setup_wns_ns": m(pe["setup_wns_ns"], pe_f, "ns"),
    "pe_hold_ws_ns": m(pe["hold_ws_ns"], pe_f, "ns"),
    "chip_route_drc": m(chip_rt.get("detailedroute__route__drc_errors"), chip_rt_f),
    "pe_route_drc": m(pe_rt.get("detailedroute__route__drc_errors"), pe_rt_f),
    "chip_power_mw_indicative": m(chip["power_total_w"] * 1e3, chip_f + ".power.txt (OpenSTA, default activity, typical corner 1.1 V)", "mW, indicative only"),
    "pe_power_mw_indicative": m(pe["power_total_w"] * 1e3, pe_f + ".power.txt (one PE incl. its SRAM, default activity)", "mW, indicative only"),
    "chip_plus_pe_power_mw_indicative": m(chip["power_total_w"] * 1e3 + n_pe * pe["power_total_w"] * 1e3,
        "chip top level + 168 x PE (the PE timing model has no power data, so the chip run excludes PE power)",
        "mW, indicative only, default activity, 1.1 V typical"),
    "tests_pass": m([n_pass, n_tests], reg_f),
    "scaled_to_65nm": {
        "formula": "A65 = A45 x (65/45)^2 = A45 x %.4f" % S,
        "core_area_mm2_scaled": chip["core_um2"] / 1e6 * S,
        "die_area_mm2_scaled": chip["die_um2"] / 1e6 * S,
        "logic_area_mm2_scaled": logic_um2 / 1e6 * S,
    },
    "published": {k: pub[k] for k in ("logic_kgates_nand2", "logic_kgates_nand2_logic_only", "core_area_mm2", "die_area_mm2",
                                       "clock_mhz_nominal", "power_mw", "pe_count",
                                       "glb_banks", "glb_kbytes")},
}
json.dump(M, open(out_f, "w"), indent=1)
print(json.dumps({k: (v["value"] if isinstance(v, dict) and "value" in v else v) for k, v in M.items()}, indent=1))
