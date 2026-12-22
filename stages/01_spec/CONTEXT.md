# Stage 01: spec — turn the brief into a buildable plan

## Inputs
- Working: `../../input/<design>_brief.md`
- Reference: `../../_config/toolchain.md` (available memory macros), `../../_config/conventions.md`

## Process
1. List every block, its interface (ports, widths, handshakes) and how blocks connect.
2. Map every memory to a `fakeram45` macro or to flip-flops; justify each choice.
3. Name the block that repeats and will be hardened once as a macro.
4. Write the verification plan: golden model, unit tests, the system test.
5. Sketch the physical plan: rough area of each block, macro count, a first die size.
6. Put every published number and every acceptance criterion in `targets.json`.

## Outputs
- `output/spec.md`, `output/targets.json`, `output/RUNLOG.md`

## Done when
- Every number in the brief appears in `targets.json`.
- Every memory in the brief is mapped, and every block has a defined interface.
- The human has reviewed `spec.md`.
