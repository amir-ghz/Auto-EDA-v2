# Stage 02: rtl — synthesizable Verilog that matches a golden model bit for bit

## Inputs
- Working: `../01_spec/output/spec.md`, `../01_spec/output/targets.json`
- Reference: `../../_config/toolchain.md`, `../../_config/conventions.md`, `../../_config/lessons.md`

## Process
1. Write a golden model in Python that produces expected outputs for any test input.
2. Write synthesizable Verilog, one module per file, following the interfaces in `spec.md`.
3. Write a unit testbench per block, then the system test from the verification plan.
4. Run with `iverilog -Wall`; every test compares against the golden model bit for bit.
5. Synthesize each block and the top with yosys on the nangate45 liberty. Check for latches and
   unintended logic removal, and record the cell area per block.

## Outputs
- `output/rtl/`, `output/tb/`, `output/model/`
- `output/verify.md`: each test, its stimulus, pass count over total
- `output/synth.md`: cell area and NAND2-equivalent count per block, latch check
- `output/RUNLOG.md`

## Done when
- Every test passes bit for bit, including the system test.
- Synthesis is clean (no latches, nothing optimized away that the spec needs).
