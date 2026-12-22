# Stage 05: signoff — measure the result independently and compare with the paper

## Inputs
- Working: `../04_chip/output/`, `../03_blocks/output/`, `../02_rtl/output/verify.md`,
  `../01_spec/output/targets.json`
- Reference: `../../_config/conventions.md`

## Process
1. Re-read every metric from the final tool reports or database, not from earlier RUNLOGs:
   core and die area, cell area, NAND2-equivalent gates (from the liberty's NAND2 area), WNS
   and the frequency it implies, DRC count, macro count, power if estimated.
2. Build the comparison table: published, measured at 45 nm, scaled (labeled, with formula).
3. Render a die figure from the merged GDS with KLayout, and caption what it shows.
4. List what was not checked (for example LVS or other timing corners).

## Outputs
- `output/report.md`, `output/metrics.json`, `output/die.png`, `output/RUNLOG.md`

## Done when
- Every number in `report.md` names its source file, and every acceptance criterion in
  `targets.json` is marked met or not met.
