import sys, random
sys.path.insert(0, "stages/02_rtl/output/model")
import eyeriss_model as m
n = int(sys.argv[1])
for k in range(n):
    rng = random.Random(1000 + k)
    L = m.random_layer(rng)
    d = m.gen_top("work/sim/vec", "R%02d" % k, L, 1000 + k)
    i = d["info"]
    print("R%02d" % k, L, "passes", i["passes"], "rows", i["ROWS_ACT"], "Et", i["Et"])
