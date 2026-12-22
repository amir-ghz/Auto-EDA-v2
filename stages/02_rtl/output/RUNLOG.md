# RUNLOG 02_rtl

`time | event | detail`

2026-12-22T10:30:27-05:00 | stage_start | inputs: 01_spec/output/spec.md, targets.json
2026-12-22T10:30:28-05:00 | decision | added IFM_K_STRIDE (0x012) to spec register map; logged in 01_spec RUNLOG
2026-12-22T10:33:42-05:00 | fix | same ID address-map fix applied in model/eyeriss_model.py before writing cfg_regs.v
2026-12-22T10:50:52-05:00 | decision | system test simulator: Icarus runs full 168-PE chip at ~70 cycles/s (wide 168-bit/2688-bit vectors wake every reader); use Verilator 5.049 --binary --timing for tb_top; Icarus -Wall stays the compile/lint gate and unit-test simulator; L3 also run in Icarus as a cross-check
2026-12-22T10:54:58-05:00 | failure | tb_top L1 (2 channel groups) psum mismatch; D2/D3 (NCG>1) fail, D1 (NCG=1, full 168 PEs) passes
2026-12-22T10:54:58-05:00 | fix | first-pass zero source pre-filled the head PE pin FIFO with stale zeros popped on the next pass; eyr_fifo gains clr, pe flushes pin FIFO on start (rtl/eyr_fifo.v, rtl/pe.v)
2026-12-22T11:04:14-05:00 | tool_run | tools/synth.sh x15 modules (yosys 0.64, container), work/synth/, 15 parallel jobs, ~1 min wall, 0 latches; pe 10,877 um2 logic; chip logic 1,890,539 um2 = 2,369k NAND2-eq (synth.md)
2026-12-22T11:04:14-05:00 | tool_run | tools/regress.sh: vectors + 4 Icarus unit tests + 46 Verilator system tests, xargs -P 48, ~3 min wall incl. 74 s Verilator build; 50/50 PASS (sim/regress_results.txt)
2026-12-22T11:04:14-05:00 | failure | tb_gin 3845 errors: TB read 28-bit packet words (1+2+4 hex digits) into a 26-bit reg
2026-12-22T11:04:14-05:00 | fix | tb/tb_gin.v: PK widened to 28 bits, fields sliced explicitly; 11,903/11,903 deliveries pass
2026-12-22T11:04:14-05:00 | failure | first tb_top L3 run hung (PE waiting in LOAD): vectors were generated before the ID address-map fix
2026-12-22T11:04:14-05:00 | fix | regenerated vectors; regress.sh always regenerates vectors before simulating
2026-12-22T11:04:14-05:00 | decision | Icarus X seen in the hung run (prd_busy=x) was from the stale-vector run; Icarus L3 and D3 pass after fixes, so no X bug remains
2026-12-22T11:04:14-05:00 | stage_end | verify.md 50/50 bit-exact incl. 40 random layers; synth.md 0 latches; gate pre-approved by human (no wait)
2026-12-22T11:12:26-05:00 | fix | revisit from stage 03: pe_array registers start/rst/cfg once per row (chip-wide broadcast becomes one flop hop); regress.sh 50/50 PASS after change (work/sim/regress.txt)
