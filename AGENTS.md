# Auto-EDA v2

This workspace takes a digital design from a written brief to a routed, DRC-clean GDSII layout
with open-source tools (Yosys, OpenROAD, KLayout, Icarus Verilog) on the 45 nm nangate45 platform.
There are no agent roles. One agent does the work by reading the files below when it needs them.

## Map

| Path | What it is | Read it when |
|---|---|---|
| `CONTEXT.md` | which stage handles which request | every new request |
| `input/` | the design brief: what to build and the published numbers to match | stage 01 |
| `stages/0N_*/CONTEXT.md` | one stage's contract: inputs, process, outputs, done-when | you work on that stage |
| `stages/0N_*/references/` | notes that only that stage needs | the contract lists them |
| `stages/0N_*/output/` | what the stage produced; the next stage reads it | handing off |
| `_config/toolchain.md` | where the tools are and how to call them | before running any tool |
| `_config/conventions.md` | rules for every stage: logging, measurement, long jobs, git | once per session |
| `_config/lessons.md` | failures already solved in this workspace | whenever a tool run fails |
| `tools/` | small scripts for mechanical work | the contract or a lesson points to one |
| `work/` | build trees and scratch (gitignored) | never commit it |
| `README.md` | the human write-up of a past run | never: it would leak that run's answers |

## Rules

- Work one stage at a time and read only what its contract lists.
- Each stage ends at a review gate: finish `output/`, update `output/RUNLOG.md`, commit, then
  summarize for the human. Continue to the next stage only if the human said so.
- When a tool run fails and you find the fix, add it to `_config/lessons.md`. Fix the source
  (contract, lesson, script) so the next run does not repeat the failure.
- Do not read `README.md`. It describes a past run for humans.
- Stay inside this folder. Do not read `~/amir/Auto-EDA`, `~/amir/research` or any other project on
  this machine. You may use the tools in `_config/toolchain.md` and public documentation.
