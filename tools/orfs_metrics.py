#!/usr/bin/env python3
"""Print key metrics of one ORFS run from its logs/*/*.json files (no other source).
usage: orfs_metrics.py <work_dir> <design_name> [--md]"""
import json, glob, os, sys
wd, dn = sys.argv[1], sys.argv[2]
L = glob.glob(os.path.join(wd, "logs", "*", dn, "base"))[0]
def j(stage):
    p = os.path.join(L, stage + ".json")
    return json.load(open(p)) if os.path.exists(p) else {}
r, f, c = j("5_2_route"), j("6_report"), j("4_1_cts")
def g(d, *keys):
    for k in keys:
        if k in d: return d[k]
    return None
m = {
  "die_um2": g(f, "finish__design__die__area"),
  "core_um2": g(f, "finish__design__core__area"),
  "stdcell_um2": g(f, "finish__design__instance__area__stdcell"),
  "macro_um2": g(f, "finish__design__instance__area__macros"),
  "macros": g(f, "finish__design__instance__count__macros"),
  "util": g(f, "finish__design__instance__utilization"),
  "setup_ws_ns": g(f, "finish__timing__setup__ws"),
  "setup_tns_ns": g(f, "finish__timing__setup__tns"),
  "hold_ws_ns": g(f, "finish__timing__hold__ws"),
  "route_drc": g(r, "detailedroute__route__drc_errors"),
  "route_wl_um": g(r, "detailedroute__route__wirelength"),
  "power_w": g(f, "finish__power__total"),
}
if "--md" in sys.argv:
    print(" | ".join(str(v) for v in m.values()))
else:
    print(json.dumps(m, indent=1))
