# Stage 04: chip — assemble all macros, then place, route and merge the full chip

## Inputs
- Working: `../03_blocks/output/`, `../02_rtl/output/rtl/` (top level), `../01_spec/output/spec.md`
- Reference: `../../_config/toolchain.md`, `../../_config/conventions.md`, `../../_config/lessons.md`

## Process
1. Write the chip config: die and core size, macro placement for every PE and memory, power
   grid, constraints.
2. Check that the placement fits before starting a long run.
3. Run the ORFS flow to a routed, merged GDS in `work/`. Independent trials may run in parallel
   (the machine has 128 cores); record each one.
4. On congestion, DRC or timing failures, change one thing at a time, re-run, and log it.
   Every solved failure goes into `_config/lessons.md`.

## Outputs
- `output/config/`, `output/reports/` (timing, DRC, area, utilization, power if available)
- `output/trials.md`: each trial with parameters, result and wall time
- `output/RUNLOG.md`

## Done when
- All macros placed, detailed route with 0 DRC violations, WNS ≥ 0 at the target clock, and a
  merged GDS exists in `work/`.
