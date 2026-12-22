#!/usr/bin/env bash
# Append one RUNLOG line: tools/log.sh <stage-dir-name> <event> <detail...>
# Example: tools/log.sh 01_spec decision "GLB bank -> fakeram45_512x64 (exact 4 KB)"
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
stage="$1"; event="$2"; shift 2
f="$root/stages/$stage/output/RUNLOG.md"
[ -f "$f" ] || printf '# RUNLOG %s\n\n`time | event | detail`\n\n' "$stage" > "$f"
printf '%s | %s | %s\n' "$(date -Iseconds)" "$event" "$*" >> "$f"
