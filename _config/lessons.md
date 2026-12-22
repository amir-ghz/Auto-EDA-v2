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
