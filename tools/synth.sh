#!/usr/bin/env bash
# Synthesize one module of stages/02_rtl/output/rtl with yosys (ORFS container) on nangate45.
# tools/synth.sh <top> [blackbox-module ...]  -> work/synth/<top>/{synth.log,stat.txt,netlist.v}
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"; top="$1"; shift; bb="$*"
w="$root/work/synth/$top"; mkdir -p "$w"
P=/OpenROAD-flow-scripts/flow/platforms/nangate45
cat > "$w/synth.ys" <<YS
read_liberty -lib $P/lib/fakeram45_256x16.lib
read_liberty -lib $P/lib/fakeram45_512x64.lib
read_verilog -defer $(ls "$root"/stages/02_rtl/output/rtl/*.v | tr '\n' ' ')
hierarchy -check -top $top
$( [ -n "$bb" ] && echo "blackbox $bb" )
proc
tee -o $w/latch_check.txt select -list t:\$dlatch t:\$adlatch t:\$dlatchsr
synth -top $top -flatten
tee -o $w/latch_check_after.txt select -list t:\$*latch*
dfflibmap -liberty $P/lib/NangateOpenCellLibrary_typical.lib
abc -liberty $P/lib/NangateOpenCellLibrary_typical.lib
opt_clean
tee -o $w/stat.txt stat -liberty $P/lib/NangateOpenCellLibrary_typical.lib -liberty $P/lib/fakeram45_256x16.lib -liberty $P/lib/fakeram45_512x64.lib
write_verilog -noattr $w/netlist.v
YS
apptainer exec "${ORFS_SIF:-$HOME/eda/orfs.sif}" yosys -q -l "$w/synth.log" "$w/synth.ys" > /dev/null
grep -E "Chip area|cells$|DFF|fakeram" "$w/stat.txt" | head -20
