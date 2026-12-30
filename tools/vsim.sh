#!/usr/bin/env bash
# Build tb_top once with Verilator (multi-threaded C++ compile), then run layers in parallel.
# tools/vsim.sh build            -> work/sim/vl/Vtb_top
# tools/vsim.sh run <L> [seed]   -> work/sim/vl_<L>_s<seed>.log, prints RESULT line
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"; B="${OSS_CAD:-$HOME/eda/oss-cad-suite}/bin"
o="$root/stages/02_rtl/output"; w="$root/work/sim"
if [ "$1" = build ]; then
  rm -rf "$w/vl"; mkdir -p "$w/vl"
  $B/verilator --binary --timing -j 32 -O3 --x-assign fast --x-initial fast -Wno-fatal -Wno-lint -Wno-style \
    --top-module tb_top -Mdir "$w/vl" "$o"/rtl/*.v "$o"/sim_models/*.v "$o/tb/tb_top.v" > "$w/vl_build.log" 2>&1 \
    || { tail -30 "$w/vl_build.log"; exit 1; }
  echo "built $w/vl/Vtb_top"
else
  L="$2"; s="${3:-1}"; v="$w/vec/$L"
  (cd "$root" && "$w/vl/Vtb_top" $(cat "$v.args") +VEC="$v" +SEED="$s" > "$w/vl_${L}_s$s.log" 2>&1) || true
  grep -E "RESULT|ERROR" "$w/vl_${L}_s$s.log" | head -12
  grep -q RESULT "$w/vl_${L}_s$s.log" || echo "RESULT $L NO-RESULT FAIL"
fi
