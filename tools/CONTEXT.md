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
