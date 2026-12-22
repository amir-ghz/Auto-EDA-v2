#!/usr/bin/env bash
# Full stage-02 regression, in parallel: vectors -> 4 unit tests (Icarus) + system layers
# L1-L3, D1-D3 and 40 random layers (Verilator). Summary in work/sim/regress.txt
set -uo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"; cd "$root"
PY=/home/user/anaconda3/envs/isca/bin/python; V=work/sim/vec; M=stages/02_rtl/output/model
mkdir -p $V
$PY $M/eyeriss_model.py all --out $V --seed 1 > /dev/null
$PY - <<'P'
import sys; sys.path.insert(0, "stages/02_rtl/output/model"); import eyeriss_model as m
D = {"D1": dict(C=4,M=4,H=16,W=16,R=3,S=3,U=1,t=4,q=1,p=2,Et=14,SH=8,RELU=1,zf=0.5,amp=2048),
     "D2": dict(C=4,M=2,H=8,W=8,R=3,S=3,U=1,t=1,q=1,p=2,Et=6,SH=8,RELU=0,zf=0.5,amp=2048),
     "D3": dict(C=2,M=2,H=8,W=8,R=3,S=3,U=1,t=1,q=1,p=1,Et=6,SH=0,RELU=0,zf=0.0,amp=8)}
for k, L in D.items(): m.gen_top("work/sim/vec", k, L, 1)
P
(cd "$root" && $PY $M/gen_random_layers.py 40 > work/sim/rand_layers.txt)
tools/vsim.sh build > /dev/null || exit 1
for t in pe rlc gin glb; do tools/sim.sh tb_$t $V/$t.args > work/sim/regress_$t.out 2>&1 & done
for L in L1 L2 L3 D1 D2 D3 $(seq -f "R%02g" 0 39); do echo $L; done | \
  xargs -P 48 -I{} sh -c 'tools/vsim.sh run {} 7 | sed "s/  */ /g" | grep RESULT' > work/sim/regress_top.out
wait
cat work/sim/regress_{pe,rlc,gin,glb}.out work/sim/regress_top.out | grep RESULT > work/sim/regress.txt
echo "PASS $(grep -c PASS work/sim/regress.txt) / $(wc -l < work/sim/regress.txt)"
