#!/usr/bin/env bash
# Run an ORFS make target for a design config in its own work dir, detached-friendly.
# tools/orfs.sh <config.mk> <work_dir> <cores> <target> [MAKEVAR=val ...]
set -uo pipefail
cfg="$1"; wd="$2"; cores="$3"; tgt="$4"; shift 4
mkdir -p "$wd"
start=$(date +%s)
mkdir -p "$wd/xdg"; chmod 700 "$wd/xdg"
apptainer exec --bind "$HOME" --env XDG_RUNTIME_DIR="$wd/xdg" "${ORFS_SIF:-$HOME/eda/orfs.sif}" bash -c \
  "cd /OpenROAD-flow-scripts/flow && make DESIGN_CONFIG=$cfg WORK_HOME=$wd NUM_CORES=$cores $* $tgt" > "$wd/make_$tgt.log" 2>&1
rc=$?
echo "target=$tgt rc=$rc wall_s=$(( $(date +%s) - start ))" | tee -a "$wd/runs.txt"
exit $rc
