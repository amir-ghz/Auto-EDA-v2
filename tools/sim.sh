#!/usr/bin/env bash
# Compile and run one testbench with Icarus: tools/sim.sh <tb_name> <vec_args_file> [extra plusargs]
# Writes work/sim/<tb>_<tag>.log ; prints the RESULT line.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"; B="${OSS_CAD:-$HOME/eda/oss-cad-suite}/bin"
tb="$1"; args="$2"; shift 2; tag="$(basename "$args" .args)"
o="$root/stages/02_rtl/output"; w="$root/work/sim"; mkdir -p "$w"
$B/iverilog -Wall -g2005 -s "$tb" -o "$w/$tb.$tag.vvp" "$o"/rtl/*.v "$o"/sim_models/*.v "$o/tb/$tb.v" 2> "$w/$tb.$tag.compile.log" || { cat "$w/$tb.$tag.compile.log"; exit 1; }
$B/vvp -n "$w/$tb.$tag.vvp" $(cat "$args") "$@" > "$w/${tb}_$tag.log" 2>&1 || true
grep -E "RESULT|ERROR|rror" "$w/${tb}_$tag.log" | head -20
grep -q RESULT "$w/${tb}_$tag.log" || echo "RESULT $tb $tag NO-RESULT FAIL"
