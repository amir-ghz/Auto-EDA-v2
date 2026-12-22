# Stage 03: blocks — harden the repeated block into a reusable macro

## Inputs
- Working: `../02_rtl/output/rtl/`, `../01_spec/output/spec.md` (physical plan)
- Reference: `../../_config/toolchain.md`, `../../_config/conventions.md`, `../../_config/lessons.md`

## Process
1. Write an ORFS design config and timing constraints for each block to harden.
2. Run the ORFS flow through routing and abstract generation in `work/`.
3. Read the reports: timing at the target clock, routed DRC count, area, utilization.
4. Adjust size, density or constraints and re-run until the block meets "Done when".
   Record every trial in `output/<block>/trials.md`.

## Outputs
- `output/<block>/`: config, constraints, `.lef`, `.lib`, `.gds`, `report.md`, `trials.md`
- `output/RUNLOG.md`

## Done when
- Each block: 0 routed DRC violations, WNS ≥ 0 at the target clock, abstract (LEF + liberty +
  GDS) generated, and the macro outline fits the chip plan.
