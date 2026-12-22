# tools/

Small scripts for mechanical work (config generation, report parsing, rendering). Add a line here
for each script: name, what it does, which stage uses it.

| Script | Does | Used by |
|---|---|---|
| `log.sh` | append a timestamped `time \| event \| detail` line to a stage RUNLOG | all |
| `sim.sh` | compile + run one Icarus testbench (`iverilog -Wall`), prints RESULT | 02 |
| `vsim.sh` | build tb_top with Verilator once, run a system-test layer | 02 |
| `regress.sh` | full stage-02 regression in parallel (vectors, 4 unit + 46 system tests) | 02 |
| `synth.sh` | yosys synthesis of one module on nangate45, stat + latch check | 02 |
| `orfs.sh` | run one ORFS make target with its own WORK_HOME, NUM_CORES; logs make_<target>.log, runs.txt | 03, 04 |
| `orfs_metrics.py` | key metrics of one ORFS run from its logs/*.json (die, util, WNS, hold, DRC, power) | 03, 04, 05 |
| `render_gds.py` | KLayout batch render of a GDS to PNG (layer colours from the platform .lyp) | 05 |
| `signoff.tcl` | OpenROAD script: reload final odb+sdc+spef, recompute areas, macro counts, WNS/TNS/hold, power | 05 |
| `make_metrics.py` | build stage-05 metrics.json from signoff JSONs, route JSONs, targets.json, test results (scaled values labeled) | 05 |
| `annotate_die.py` | label regions and add a caption strip to the KLayout die render (Pillow) | 05 |
| `make_report.py` | write stage-05 report.md from metrics.json, targets.json, regression results, DRV report | 05 |
