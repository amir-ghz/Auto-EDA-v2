# Routing

| Request | Go to |
|---|---|
| Build or replicate a design from a brief | `stages/01_spec`, then each stage in order |
| Change the architecture, memory plan or targets | `stages/01_spec` |
| RTL bug, new test, gate count | `stages/02_rtl` |
| A repeated block fails timing or design rules | `stages/03_blocks` |
| Floorplan, macro placement, routing, congestion, chip DRC | `stages/04_chip` |
| Final numbers, comparison with the paper, die figure | `stages/05_signoff` |
| "Where are we?" | every `stages/*/output/RUNLOG.md`, newest lines last |

Stage order is 01 → 02 → 03 → 04 → 05. A stage starts only when the previous stage's `output/`
meets its "Done when" list. Going back to an earlier stage is allowed; log it in both RUNLOGs.

Shared by all stages: `_config/` (toolchain, conventions, lessons), `tools/` (scripts),
`work/` (scratch).
