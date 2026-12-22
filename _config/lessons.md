# Lessons

Failures solved in this workspace. Append one entry per failure, three lines at most.

<!-- Format:
### <symptom as it appears in the log>
- Cause: ...
- Fix: ... (file or script changed)
-->

### Icarus runs the full 168-PE chip at ~70 cycles/s (tb_top looks hung)
- Cause: wide flat vectors (168-bit valid, 2688-bit psum buses) wake every reader on any bit change.
- Fix: system test runs in Verilator 5 `--binary --timing` (`tools/vsim.sh`); Icarus kept for unit tests.

### Multi-pass layers wrong, single channel-group layers right (psum read-back)
- Cause: first-pass zero source (valid=1, data=0) pre-filled the head PE's pin FIFO; stale zeros popped next pass.
- Fix: PE flushes its pin FIFO on start (`eyr_fifo.clr`, rtl/pe.v). Test multi-pass layers early.

### Simulation vectors silently stale after a model change
- Cause: vectors in work/sim/vec were generated before the register-map edit.
- Fix: `tools/regress.sh` regenerates all vectors before every run.

### [ERROR GUI-0077] QStandardPaths: error creating runtime directory '/run/user/1008' (6_report)
- Cause: the final report's screenshot runs Qt inside the read-only container without XDG_RUNTIME_DIR.
- Fix: tools/orfs.sh passes `--env XDG_RUNTIME_DIR=<work_dir>/xdg` (created, mode 700).

### [ERROR PDN-0006] VDD on metal5 is blocked by obstructions on metal6 for <macro> (chip floorplan)
- Cause: nangate45 platform config.mk hard-sets MAX_ROUTING_LAYER = metal10 after the design config, so a block's cap is ignored (GRT log: "Max routing layer: metal10").
- Fix: `override export MAX_ROUTING_LAYER = metal5` in the block config.mk; check the GRT log line and the OBS layers in the abstract LEF.

### hold violation count > 0 after 6_report (chip), although CTS/GRT reported hold met
- Cause: hold repair runs on estimated parasitics with 0 margin; final SPEF shifts short GIN->PE-macro paths by ~20 ps (macro model hold 0.14 ns).
- Fix: HOLD_SLACK_MARGIN = 0.04 in the chip config.mk (0.1 hit RSZ-0060 max buffer count with 19k buffers).

### finish__timing__drv__max_cap > 0 on long broadcast nets to many macros (chip)
- Cause: post-GRT repair_design leaves some (28 here); detailed-route SPEF raises it (99). CAP_MARGIN/SLEW_MARGIN 25 made it worse (129).
- Fix: POST_GLOBAL_ROUTE_TCL second pass `repair_design -max_wire_length 400 -cap_margin 40 -slew_margin 20`, hold repair, DPL, incremental GRT (stages/04_chip/output/config/post_grt_repair.tcl): 0/0 DRVs.

### Published gate count does not match between paper versions (Eyeriss 1,852k vs 1,176k)
- Cause: ISSCC 2016 counts all std cells incl. register scratchpads; JSSC 2017 Table IV counts logic only.
- Fix: record each published number with its table and definition in targets.json; compare like with like.
