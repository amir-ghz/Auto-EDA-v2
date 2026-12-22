# RUNLOG 01_spec

`time | event | detail`

2026-12-22T10:27:16-05:00 | stage_start | brief input/eyeriss_brief.md
2026-12-22T10:27:16-05:00 | human | asked: replicate Eyeriss from input/eyeriss_brief.md; run all stages 01-05 in order without stopping at review gates; log per _config/conventions.md
2026-12-22T10:27:16-05:00 | decision | review gates: human pre-approved continuing through all gates, so each gate is logged and committed but not waited on
2026-12-22T10:27:26-05:00 | human | asked mid-run: use all server resources effectively and in parallel to reach results fast
2026-12-22T10:27:26-05:00 | decision | parallel plan: unit/system sims run concurrently; PE harden runs >=4 size/density trials concurrently; chip runs parallel trials; ORFS NUM_CORES set per job so total stays <~100 of 128 cores (machine shared, load ~10 at start)
2026-12-22T10:28:52-05:00 | decision | filter spad 224x16 -> fakeram45_256x16 (smallest fakeram holding it; SRAM as in Eyeriss); ifmap 12x16 and psum 24x16 spads -> DFF
2026-12-22T10:28:52-05:00 | decision | GLB bank 4 KB -> fakeram45_512x64 (exact size, 64-bit = RLC word); 27 banks
2026-12-22T10:28:52-05:00 | decision | repeated block = pe (1 SRAM + spads + MAC + 4 FIFOs); hardened once, instantiated 168x
2026-12-22T10:28:52-05:00 | decision | arithmetic: 16x16 signed product, arithmetic shift SH, truncate to 16b, mod-2^16 accumulate (order independent, so golden model is a direct conv)
2026-12-22T10:28:52-05:00 | decision | zero gating as data gating (SRAM CE, operand regs, acc write disabled), cycle count unchanged; verified by gated-cycle count vs model
2026-12-22T10:28:52-05:00 | decision | host computes derived config (strides, counts, ID tables) -> no dividers/multipliers in controller; mirrors Eyeriss scan-chain config
2026-12-22T10:28:52-05:00 | decision | physical: PE macro metal1-5, power pins metal5; chip connects with metal6 straps; first die ~2.8x2.8 mm
2026-12-22T10:28:53-05:00 | stage_end | spec.md, targets.json written; gate pre-approved by human (no wait)
2026-12-22T10:30:28-05:00 | decision | revisit from stage 02: added register 0x012 IFM_K_STRIDE=q*H*W so the ifmap sender needs no multiplier (spec.md 4.7)
2026-12-22T10:33:42-05:00 | fix | ID-table addresses 0x100+3i+g overlapped row-ID range 0x200 (i up to 167 -> 0x2F7); moved to col 0x400+256g+i, row 0x200+16g+r (spec.md 4.7)
2026-12-22T16:46:57-05:00 | human | correction after the run: brief gave 1,852k (ISSCC 2016, incl. register spads) as JSSC logic size; JSSC 2017 Table IV says 1,176k logic only. Brief and targets.json now carry both with sources
