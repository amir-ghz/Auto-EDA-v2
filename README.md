# Auto-EDA v2: the same chip, built from a folder instead of a team of agents

I'm a PhD student working on hardware accelerators. Earlier this year I built
[Auto-EDA](https://github.com/amir-ghz/Auto-EDA) (v1): a set of AI agent roles, skills and hard-won
rules that let a coding agent take Verilog to a routed chip layout with free tools. Its showcase was
a replica of MIT's Eyeriss accelerator, 168 processing elements on a 45 nm layout.

Then I watched a talk by Jake Van Clief arguing that most agent setups are over-built, and that a
clean folder structure does the same job. His method is written up as a paper, *Interpretable
Context Methodology* (ICM). I wanted to know if that holds for something as hard as chip design.

So I ran an experiment. I gave Claude an empty folder laid out the ICM way, the Eyeriss paper's
numbers and the paths to the tools. No agents, no skills, none of v1's rules or code. Then I asked it
to build Eyeriss again, from RTL to a routed chip, and I measured how it went against the v1 run.

This README is the full story: what v1 was, why I tried v2, how the folder is built, what happened
hour by hour, what the chip looks like, how I checked it, and what the comparison taught me,
including two mistakes it exposed in v1.

<p align="center">
  <img src="stages/05_signoff/output/die.png" width="720" alt="Routed Eyeriss replica, 2.48 x 2.48 mm, 45 nm">
</p>
<p align="center"><em>The chip v2 built: 168 processing elements and a 108 KB global buffer, routed on a 2.48 × 2.48 mm, 45 nm die with open-source tools. 0 design-rule violations, 0 electrical violations, timing met at 200 MHz.</em></p>

---

## Contents

1. [The result in one table](#1-the-result-in-one-table)
2. [Background: what v1 is](#2-background-what-v1-is)
3. [The idea behind v2](#3-the-idea-behind-v2)
4. [What I asked for](#4-what-i-asked-for)
5. [How the v2 folder is built](#5-how-the-v2-folder-is-built)
6. [What happened during the run](#6-what-happened-during-the-run)
7. [The chip](#7-the-chip)
8. [How I checked it](#8-how-i-checked-it)
9. [v1 against v2, in full](#9-v1-against-v2-in-full)
10. [What the comparison exposed in v1](#10-what-the-comparison-exposed-in-v1)
11. [Why the folder structure worked better](#11-why-the-folder-structure-worked-better)
12. [Where v2 falls short](#12-where-v2-falls-short)
13. [How fair is this comparison](#13-how-fair-is-this-comparison)
14. [Explaining this in an interview](#14-explaining-this-in-an-interview)
15. [Reproduce it](#15-reproduce-it)
16. [Sources](#16-sources)

---

## 1. The result in one table

| | v1: agents and skills | v2: one folder |
|---|---|---|
| Instruction text the agent starts with | 7,632 words (7 agent roles, 11 skills, AGENTS.md), plus 19,606 words of docs and 13 hard rules | 1,639 words |
| Prior chip-design knowledge given to it | months of hard rules from earlier chip work | the paper's numbers and the tool paths only |
| Wall-clock time to a signed-off chip | 16 h 48 min (13 h 50 min of it idle, waiting for me) | **2 h 12 min** |
| Time the agent was actually working | 2 h 57 min | **2 h 12 min** |
| Bit-exact tests | 1 PE test + 1 full-chip convolution layer | **50 of 50** (4 unit + 46 full-chip layers) |
| Design-rule violations after routing | 0 | 0 |
| Timing slack at 200 MHz | +0.275 ns (211.6 MHz max) | **+2.273 ns (367 MHz max)** |
| Electrical violations (max capacitance / max slew) | **558 / 4**, not reported | **0 / 0** |
| Logic size vs. the published chip (all standard cells) | +47 % | +43 % |

v2 reached a cleaner chip, faster, with far more testing, from about a fifth of the instructions.
Section 13 explains why this is one run each and not a controlled experiment.

---

## 2. Background: what v1 is

v1 ([github.com/amir-ghz/Auto-EDA](https://github.com/amir-ghz/Auto-EDA)) is an open-source
RTL-to-GDS workflow for AI coding agents. It wraps the free toolchain (Yosys for synthesis,
OpenROAD for place and route, KLayout for layout, Icarus Verilog for simulation) on the open
FreePDK45 / NanGate45 process kit.

I built it the way most people build agent systems today: a team of roles, a library of skills and a
book of rules.

| Part | Count | What it is |
|---|---|---|
| Agent roles (`agents/*.md`) | 7 | orchestrator, RTL designer, place-and-route engineer, congestion doctor, area analyst, baseline researcher, figure artist |
| Skills (`skills/*/SKILL.md`) | 11 | rtl-verify, block-harden, chip-assemble, pnr-sweep, congestion-doctor, timing-doctor, area-audit, sram-planner, die-figure, node-port, postmortem-distill |
| Hard rules (`docs/03_HARD_RULES.md`) | 13 | lessons that each cost days, such as the metal-layer split between blocks and chip |
| Docs | 12 files | philosophy, toolchain, flow, parallelism, area method, worked example and more |

On 6 December 2026 I asked Google's Antigravity agent to use all of this to replicate Eyeriss and to keep
looping until it got close to the paper. It got there: 195 macros, 0 design-rule violations,
211.6 MHz. That run is the baseline here.

What bothered me about v1 was the weight. Seven "agents" were really one model reading different
role files. The instructions had grown to tens of thousands of words, and I could not easily tell
which of them mattered for a given step. When the agent stopped overnight, I could not see why
without digging through a JSON transcript.

---

## 3. The idea behind v2

Jake Van Clief's talk makes one argument again and again: the folder is the agent. You don't build a
system that pushes prompts into a model. You lay the prompts out as files, and let the model walk to
the ones it needs.

> "Some files and folders are really all you need."
> — Jake Van Clief, video

> "You don't want the prompts to go to the model, you want the model to navigate the prompts."
> — Jake Van Clief, video

> "Your Claude.md, your agents.md should never be bigger than this, right? If it's a little bit
> bigger for certain reasons, you better have a good reason for it."
> — Jake Van Clief, video

The paper (Van Clief and McDermott, arXiv 2603.16021) turns this into a method:

> "If the prompts and context for each stage of a workflow already exist as files in a
> well-organized folder hierarchy, you do not need a coordination framework to manage multiple
> specialized agents. You need one orchestrating agent that reads the right files at the right
> moment."
> — ICM paper, Section 1

It organizes the context into five layers, each answering one question:

| Layer | File | Question it answers | In my v2 folder |
|---|---|---|---|
| 0 | `CLAUDE.md` | Where am I? | one line: read AGENTS.md |
| 1 | `CONTEXT.md` | Where do I go? | which stage handles which request |
| 2 | `stages/NN/CONTEXT.md` | What do I do? | the stage contract: inputs, process, outputs, done-when |
| 3 | `_config/`, `references/` | What rules apply? | toolchain, conventions, lessons |
| 4 | `input/`, `stages/NN/output/` | What am I working with? | the brief and the previous stage's output |

Five ideas from the paper shaped how I built v2:

1. **One stage, one job.** Each numbered folder does one step and writes one output folder.
2. **Plain text between stages.** Markdown and JSON only, so I can open and edit anything.
3. **Load only what the stage needs.** Less unrelated text means better work on the text that
   matters (the "lost in the middle" result the paper cites).
4. **Every output is an edit surface.** A human can review and change a stage's output before the
   next stage reads it.
5. **Edit the source, not the output.** When something goes wrong, fix the contract or the rule
   that caused it, so the next run is right too.

---

## 4. What I asked for

My request to Claude, in short:

- Open a new project next to Auto-EDA, called Auto-EDA-v2.
- Understand the video and build a folder structure in that style, instead of the agents and
  skill files v1 used. Keep it neat, with nothing bloated.
- Use only the necessary starting material from v1, then replicate MIT Eyeriss with it.
- Measure how successful the AI was: time, efficiency, exactness, whatever matters.
- Don't use memory. Approach it like a raw model would.
- Don't touch the original project.

Claude interviewed me first. These were my decisions:

| Question | My answer | Why it matters |
|---|---|---|
| What to carry over from v1 | Spec and tools only | Tests whether the folder alone gets there, without v1's rules |
| How far to go | Full chip to 0 DRC | The same finish line as v1, so they can be compared |
| What to compare against | The original v1 Eyeriss run | A real baseline with its own logs and certificate |
| Where to keep it | A new private repo, committed along the way | Every stage leaves a record |
| Same chat or a new one? | A new chat | This chat knew v1's internals; a fresh session started with no memory and no history |

The last row matters. The session that built the folder knew v1 well. The session that ran
the replication was a fresh Claude Code session opened on this folder, with an empty memory. A
permission rule in `.claude/settings.json` blocked it from reading v1 or my other projects. I
checked its transcript afterwards: it never touched them.

---

## 5. How the v2 folder is built

```
Auto-EDA-v2/
├── CLAUDE.md                  Layer 0: one line, "Read AGENTS.md first"
├── AGENTS.md                  map of the folder + 4 rules
├── CONTEXT.md                 Layer 1: which stage handles which request
├── input/
│   └── eyeriss_brief.md       the only design input: published spec + acceptance bar
├── _config/                   Layer 3: stable across runs
│   ├── toolchain.md           where every tool lives and how to call it
│   ├── conventions.md         logging, measurement honesty, long jobs, git
│   └── lessons.md             starts empty; every solved failure gets 3 lines
├── stages/                    Layer 2 contracts + Layer 4 outputs
│   ├── 01_spec/      CONTEXT.md, references/, output/
│   ├── 02_rtl/       CONTEXT.md, references/, output/
│   ├── 03_blocks/    CONTEXT.md, references/, output/
│   ├── 04_chip/      CONTEXT.md, references/, output/
│   └── 05_signoff/   CONTEXT.md, references/, output/
├── tools/                     scripts the agent writes for mechanical work
└── work/                      build trees (20 GB, gitignored)
```

Every stage contract has the same four parts:

| Part | What it says | Example (stage 04) |
|---|---|---|
| Inputs | which files to read, and nothing else | the PE abstract from 03, the RTL from 02, the spec from 01 |
| Process | the steps, in order | write the chip config, check the placement fits, run, change one thing at a time on failure |
| Outputs | exactly what to leave behind | config, reports, `trials.md`, `RUNLOG.md` |
| Done when | the test that ends the stage | all macros placed, 0 DRC, slack ≥ 0, merged GDS exists |

`AGENTS.md` has only four rules:

1. Work one stage at a time and read only what its contract lists.
2. End each stage at a review gate: finish the output, update the run log, commit, summarize.
3. When a failure is solved, add it to `lessons.md` and fix the source.
4. Stay inside this folder.

The conventions file turns the run into an experiment. Every stage keeps a `RUNLOG.md`, one line
per event (`time | event | detail`), with events like `failure`, `fix`, `decision` and `human`.
Every reported number must name the file it was read from. Measured 45 nm numbers are never mixed
with numbers scaled to 65 nm.

### What I carried over from v1

The folder was meant to hold no v1 knowledge, but some did get in, through me:

| Carried over | Effect |
|---|---|
| The paper's numbers, as v1 had recorded them | included a wrong gate count (Section 10) |
| Tool and container paths | saved setup time, nothing more |
| Four process habits: check placement fits before a long run, run long jobs detached, stop jobs only by explicit process ID, keep measured and scaled numbers apart | v1 learned these the hard way; v2 got them for free |

No RTL, no configs, no scripts, and none of v1's design rules (layer split, platform overrides,
metal caps) were carried over. v2 had to find those on its own, and it did (Section 6).

---

## 6. What happened during the run

I started the session at 10:20 on 22 December 2026 and wrote one message:

> Replicate MIT Eyeriss from input/eyeriss_brief.md. Run all stages in order without stopping at
> the review gates, and log everything as _config/conventions.md says.

Six minutes later I added: *use all the server's resources in parallel.* After that I stayed out
of it until the chip was signed off.

### Timeline

```mermaid
gantt
    title Elapsed time from the first message to a signed-off chip (h:mm)
    dateFormat HH:mm
    axisFormat %H:%M
    section v1 agents and skills
    Agent working              :a1, 00:00, 01:42
    Idle until I pushed it     :crit, a2, 01:42, 15:33
    Agent working to signoff   :a3, 15:33, 16:48
    section v2 one folder
    Stages 01 to 05, signed off :b1, 00:00, 02:12
    Electrical fix I asked for  :b2, 02:35, 02:57
```

| Stage | Clock time | Took | What it did |
|---|---|---|---|
| 01 spec | 10:20 – 10:29 | 9 min | turned the brief into a buildable spec: memory map, register map, which memories are SRAM and which are flip-flops, a test plan, a floorplan |
| 02 RTL | 10:30 – 11:04 | 34 min | 16 Verilog modules, a Python golden model, 5 testbenches; 50 of 50 tests bit-exact; synthesis with 0 latches |
| 03 blocks | 11:04 – 11:32 | 28 min | hardened the processing element (PE) as a 140 × 140 µm macro; 13 trials, run in parallel |
| 04 chip | 11:15 – 12:15 | 60 min | placed 168 PEs and 27 memory banks, routed to 0 DRC, fixed hold timing; 11 trials, three at a time |
| 05 signoff | 12:15 – 12:32 | 17 min | reloaded the final layout, measured everything from scratch, rendered the die, wrote the report |
| Fix | 12:55 – 13:17 | 22 min | after I asked, removed the last electrical violations and signed off again |

Stage 03 starts before 02 ends, and 04 before 03, because the run went back to an earlier stage
when a later one found a problem in it. Each time, it wrote down why.

### The failures, and what fixed them

The run logged 14 failures and fixed all but the last on its own. The table lists the main ones,
plus two problems it caught before they became failures. Each line comes from a `RUNLOG.md`.

| When | Stage | What went wrong | What fixed it |
|---|---|---|---|
| 10:33 | 01 | Two register address ranges overlapped | moved one range in the spec and the model |
| 10:51 | 02 | Icarus simulated the full chip at 70 cycles/s, far too slow | ran full-chip tests in Verilator; kept Icarus for unit tests |
| 10:55 | 02 | Multi-pass layers gave wrong partial sums | stale zeros left in a FIFO from the previous pass; the PE now flushes it on start |
| 11:04 | 02 | 3,845 errors in the network test | a testbench bug: a 28-bit field read into 26 bits |
| 11:04 | 02 | A full-chip test hung | test vectors were older than the address fix; the script now regenerates them every run |
| 11:11 | 03 | All 4 PE trials stopped at the final report | the container is read-only; gave the tools a writable runtime folder |
| 11:14 | 03 | PE outlines of 120 – 130 µm failed | too small for the logic; this set the lower bound |
| 11:20 | 04 → 03 | Chip power grid blocked on metal 6 over every PE | the platform silently overrides the PE's routing-layer limit; forced it with `override export` |
| 11:22 | 03 | A router flag was rejected | deprecated; replaced |
| 11:28 | 03 | PE capped at metal 5 would not route (congestion) | gave the PE metals 2 – 6; the chip uses 7 – 10 above it |
| 11:34 | 04 | Three chip trials exited at once | a typo in the launch line; relaunched |
| 12:01 | 04 | 11 hold-time violations after final extraction | added a 0.04 ns hold margin; a 0.1 ns margin failed on the buffer limit |
| 12:18 | 05 | 99 max-capacitance and 1 max-slew violations on long broadcast wires | an extra repair pass after global routing (the fix I asked for) |

The run turned 7 of these into `lessons.md` entries, three lines each.

### It rediscovered v1's hard rules on its own

| v1 hard rule (learned the hard way) | v2 found it at | How |
|---|---|---|
| #2 The platform's settings beat the design's settings | 11:24, 64 min in | read the router log line "Max routing layer: metal10" and traced it to the platform file |
| #1 Blocks use the low metals, the chip owns the high ones | 11:28 | split the stack: PE on metals 2 – 6, chip on 7 – 10 |
| #13 Cap the PE at metal 6 | 11:28 | metal 5 alone was congested; v1 hit exactly this at its iteration 7 |

These are the rules that cost me the most time in v1. A fresh agent with a clear stage contract
found all three in about 25 minutes, because the contract told it to read the reports, change one
thing at a time and write down the cause.

---

## 7. The chip

![Routed Eyeriss-45 die](stages/05_signoff/output/die.png)

*The routed chip, 2.48 × 2.48 mm on the open 45 nm kit, rendered from the final layout with
KLayout. Red: the 12 × 14 array of PE macros. Blue: the 27 memory banks of the global buffer.
Green: the controller, compression codec and on-chip network. The blank rectangles are memory
models that have outlines but no internal layout.*

### What was built

| Part | Published Eyeriss | v2 |
|---|---|---|
| PE array | 12 × 14 = 168 | 12 × 14 = 168 hardened macros, 140 × 140 µm each, 172 µm pitch |
| Filter scratchpad | 224 × 16-bit SRAM | 256 × 16 SRAM model (smallest that fits; 224 used) |
| Input and partial-sum scratchpads | 12 × 16 and 24 × 16, registers | the same, as flip-flops |
| Global buffer | 108 KB in 27 banks, each 512 × 64-bit | 27 × 512 × 64-bit SRAM models (same shape as the paper) |
| Data compression | 64-bit run-length coding | 64-bit run-length encoder and decoder |
| On-chip network | multicast by row and column ID | multicast by row and column ID, plus local PE-to-PE partial-sum links |
| Zero skipping | gate the MAC when the input is zero | the same; cycle count unchanged |
| Clock | 200 MHz | 200 MHz met with 2.27 ns to spare |

### Measured against the paper

| Metric | Published (65 nm) | v2, measured at 45 nm | Note |
|---|---|---|---|
| Core area | 12.25 mm² | 6.05 mm² | 12.62 mm² when scaled by (65/45)², +3 %; the die size was not tuned to match |
| Gates, all standard cells | 1,852k (ISSCC 2016) | 2,645k | +43 % |
| Gates, logic only | 1,176k (JSSC 2017, Table IV) | about 1,801k | +53 %; uses v1's estimate of the register area |
| Timing at 200 MHz | met | met, +2.273 ns slack | max about 367 MHz |
| Design-rule violations | taped-out silicon | 0 | router check on an open kit |
| Electrical violations | – | 0 max-capacitance, 0 max-slew | |
| Power | 278 mW measured | 827 mW estimate | not comparable: default activity, no real workload |
| Peak throughput | 33.6 GMAC/s | 33.6 GMAC/s by construction | 168 MACs per cycle at 200 MHz |

---

## 8. How I checked it

I didn't take the report at face value. After the run, I went back and checked the claims myself,
using my own scripts rather than the run's:

| Claim | How I checked it | Result |
|---|---|---|
| Bit-exact RTL | re-ran the full regression on a clean copy, with 80 new random layers the run never saw | **90 of 90** bit-exact, in 2 min 16 s |
| The test is meaningful | read the golden model | the reference is a plain direct convolution, independent of how Eyeriss maps work to PEs |
| 195 macros, all placed | my own OpenROAD script on the final database | 168 PE + 27 memory, 0 unplaced |
| Fully routed | same script: every signal net with 2 or more pins | 68,431 nets, 0 unrouted |
| 0 DRC | the router's final iteration in its log | 0 violations |
| Timing | same script, with extracted wire parasitics | setup +2.273 ns, hold +0.0097 ns, at a 5.0 ns clock (checked in the constraints file) |
| Electrical | same script | 0 max-capacitance, 0 max-slew |
| Isolation | searched the session transcript for any path into v1 or my other projects | none |

---

## 9. v1 against v2, in full

| | v1 | v2 |
|---|---|---|
| Agent and model | Antigravity, Gemini | Claude Code, Claude Opus 5.5 |
| Structure | 7 agent roles + 11 skills | 5 numbered stage folders |
| Instruction text at start | 7,632 words + 19,606 words of docs | 1,639 words |
| Instruction text at end | about the same | 2,219 words (it added 7 lessons and a script table) |
| Prior design knowledge | 13 hard rules, earlier chips | none (Section 5 lists the process habits that leaked in) |
| My messages during the run | start; then "loop yourself" after it sat idle 13 h 50 min | start; "use all resources" at minute 6; "fix the max-cap violations" after signoff |
| Wall-clock to signoff | 16 h 48 min | 2 h 12 min |
| Agent working time to signoff | 2 h 57 min | 2 h 12 min |
| Layout runs | 13 iterations, 7 failed | 13 PE + 11 chip trials, every failure logged with its cause |
| Total tool time | about 4.6 h | about 3.4 h, mostly in parallel |
| Model calls | 229 (that window also included some README work) | 201 |
| Output tokens | 332k | 288k |
| Tests | 1 PE test, 1 chip layer (896 outputs) | 4 unit tests + 46 chip layers, incl. 40 random |
| PE macro | 155.8 × 151.2 µm | 140 × 140 µm |
| Die | 2.945 × 2.072 mm | 2.48 × 2.48 mm |
| Core area at 45 nm | 5.86 mm² (die size swept to land on the paper) | 6.05 mm² (not tuned) |
| Setup slack at 5 ns | +0.275 ns | +2.273 ns |
| Hold slack | +0.036 ns | +0.0097 ns |
| Max-capacitance / max-slew | 558 / 4 | 0 / 0 |
| Gates, all cells | 2,724k (+47 %) | 2,645k (+43 %) |
| Where the record lives | a JSON transcript and an iteration log | one `RUNLOG.md` per stage, plus `trials.md` and git commits |

One likely reason for v2's larger timing margin: after the first PE trial it went back to the RTL
and added a register per PE row on the chip-wide start and configuration signals, so those wires
cross one row per cycle instead of the whole chip. I have not traced v1's critical path to confirm
this is the difference.

---

## 10. What the comparison exposed in v1

Comparing two runs line by line exposed two things in v1 that I had never questioned.

**The gate-count match was not real.** v1 reported logic within +1.51 % of the paper. The paper
has two gate counts with different meanings:

| Source | Gate count | Counts |
|---|---|---|
| ISSCC 2016 chip spec | 1,852k | all standard cells, including the register scratchpads |
| JSSC 2017, Table IV | 1,176k | logic only |

The difference, 676k gates, is about what 168 PEs × 72 bytes of registers cost. v1 subtracted the
registers from its own count (logic only), then compared that with 1,852k (which includes them).
Compared like for like:

| | Published | v1 | v2 |
|---|---|---|---|
| All standard cells | 1,852k | 2,724k (+47 %) | 2,645k (+43 %) |
| Logic only | 1,176k | 1,880k (+60 %) | about 1,801k (+53 %) |

Both builds are about 1.5 times the published logic. The 1,852k number had come into the v2 brief
from v1's notes, so v2 inherited the mistake; it just happened to compare total with total.

**v1 left 558 electrical violations unreported.** Its final chip had 558 max-capacitance and 4
max-slew violations. Timing on those wires is extrapolated, so it can't be trusted. v1's signoff
certificate checked seven things, and this wasn't one of them. v2's signoff contract told it to
re-measure everything from the final database, so it found its own 99 violations. It first
planned to report them as open; when I asked, it fixed them.

I've corrected both in the public v1 README (commit `f93b575`).

---

## 11. Why the folder structure worked better

Here is what I think made the difference, each tied to what the paper and the video argue.

### One model reading the right files beats seven roles

v1 had seven agents, but they were all the same model reading a different role file. The
paper's point is that the roles were never the useful part. The context was:

> "You need one orchestrating agent that reads the right files at the right moment."
> — ICM paper, Section 1

In v2 the "role" is the stage contract. When stage 03 runs, the model reads how to harden a
block and nothing about drawing figures or researching baselines.

### Less text, better attention

> "The more irrelevant material in the context window, the worse the model performs on the
> material that matters."
> — ICM paper, Section 2.2, citing Liu et al., "Lost in the Middle"

> "Stage-specific context loading, where each stage only sees the files it needs, prevents the
> problem rather than treating it after the fact."
> — ICM paper, Section 2.2

v1's instructions were over 27,000 words. v2 started with 1,639. The rules v1 learned the hard way,
v2 found in 25 minutes, because the contract kept it focused on reading its own reports.

### No bloated agents

> "Rather than having an agent that's always bloated or always becoming a certain thing, you get
> an agent the way you want it, the way you need it, running the commands that you want when you
> ask that question."
> — Jake Van Clief, video

v2 has no persona files at all. Its scripts (`tools/`) are plain shell and Python that do the
mechanical work: run a flow, parse a report, render a picture. The paper calls this out too:
"Local scripts handle the mechanical work that does not need AI."

### You can see everything, for free

> "Because every intermediate output is a plain file, the system is observable by default. There
> is no logging layer to build, no dashboard to configure, no special tooling to inspect pipeline
> state. You open a folder and read the files."
> — ICM paper, Section 5.3

Every number in this README came from a file in this folder: a `RUNLOG.md` line, a `trials.md`
row, a report. To measure v1 I had to parse Antigravity's JSON transcript and guess where its
idle time came from.

> "If I want to change something or I want to read it myself or just look at it, I know where it is."
> — Jake Van Clief, video

### Fix the source, not the output

> "Editing the output fixes this run. Editing the source fixes every future run."
> — ICM paper, Section 6.3

v2 did this on its own. When a test hung on stale vectors, it fixed the script so vectors are
always regenerated. When the platform overrode a setting, it wrote the cause and the fix into
`lessons.md`. When I found the wrong gate count after the run, I fixed the brief and the targets
file, then regenerated the report with the run's own scripts. The report changed in that one row.

### The contract says when you are done

Each stage ends with a "done when" test. Stage 05's contract said to re-extract every number
from the final layout independently. That one sentence is why v2 found its own electrical
violations and v1 never did.

### It is not tied to one tool or model

> "Every single one of your employees could point at this same folder and it's going to get
> pretty much the same outcome out of all of them."
> — Jake Van Clief, video

The folder has no framework in it, just text files and scripts. Any agent that can read a
file and run a command can use it, and I can read it with no agent at all.

### Where the paper says it does not fit, and what happened here

> "Workflows that require complex branching logic based on AI decisions mid-pipeline are awkward
> in ICM."
> — ICM paper, Section 5.2

Chip design does loop back: the chip stage found a problem in the PE, and the PE stage found one
in the RTL. The paper's straight pipeline doesn't model that. In practice it worked fine. The
agent went back a stage, logged a `decision` line saying why, fixed it, and came forward again. The
logs show four such revisits, all clean.

---

## 12. Where v2 falls short

| Issue | Detail |
|---|---|
| Throughput | On its largest test layer it ran 13.1 MACs per cycle, 7.8 % of the 168 peak. The real chip averages 69 % on AlexNet (23.1 of 33.6 GMAC/s). The input network moves one value per cycle, which starves the array. The report says so; it does not claim the paper's throughput |
| Logic size | About 1.5 times the published gate count, like v1 |
| Not checked | layout-versus-schematic (LVS), a full KLayout design-rule deck (it timed out after 30 min on one PE), slow and fast timing corners, gate-level simulation |
| Power | 827 mW from default switching activity; not comparable with the measured 278 mW |
| Memories | the SRAMs are models with timing and size, not real compiled memories |
| Needed a nudge | it first planned to report the electrical violations as an open item; it fixed them only when I asked |
| Housekeeping | a launch typo left a junk folder (since removed) and a few garbled log lines |

v1 has the same unchecked items, except throughput and electrical violations: it measured neither.

---

## 13. How fair is this comparison

This is one run each, not a controlled experiment. Read it as a strong data point, not proof.

| Difference | Which way it cuts |
|---|---|
| Different agents and models (Antigravity with Gemini vs. Claude Code with Opus 5.5) | could favor either; the model alone may explain some of the gap |
| v1 also had to build its tooling the first time; v2 got the tool paths | favors v2 |
| v2 got four process habits from v1 through me (Section 5) | favors v2 |
| v2 got none of v1's design rules and had to find them | favors v1 |
| v1's 13 h 50 min idle time was the agent stopping, not working | I report agent working time separately for this reason |
| v1's window also included a little README work | slightly inflates v1's token count |

The ICM paper is upfront that its own evidence is practitioner experience:

> "No controlled comparison has been conducted between ICM's staged context loading and a
> monolithic prompting approach on the same tasks."
> — ICM paper, Section 4.6

This experiment is one small step toward that comparison, on a much harder task than the paper's
examples (video scripts and slide decks).

---

## 14. Explaining this in an interview

**The 60-second version.** I built an open-source tool that lets AI agents design chips with free
tools, and used it to rebuild MIT's Eyeriss accelerator. It worked, but the setup was heavy: seven
agent roles, eleven skills, about 27,000 words of instructions. So I tested a lighter idea, from a
recent paper called Interpretable Context Methodology: replace the agents with a folder of
numbered stages, each with a short contract, and let one model walk through it. With no prior chip
rules and 1,600 words of instructions, a fresh agent built the same chip in 2 hours 12 minutes
instead of almost 17. It ran 50 bit-exact tests instead of 2, met timing with eight times more
margin, and finished with zero electrical violations where v1 had 558. Comparing the two also
caught a gate-count error that had made v1 look better than it was, and I corrected it.

**Questions I'd expect.**

| Question | My answer |
|---|---|
| Isn't it just a better model? | Possibly some of it. But the rules v2 rediscovered are the same ones v1 learned the hard way, and it found them by reading reports the contracts told it to read. The structure gave it the habit; the model supplied the skill |
| Why does less instruction text help? | Models do worse when the useful text is buried in irrelevant text. Each stage here sees one page of instructions about one job |
| How do you know the chip is right? | I re-ran its tests with 80 new random layers (90 of 90 passed), and re-measured the layout with my own scripts: every net routed, timing met, no violations |
| What did the comparison teach you about v1? | That I had trusted two numbers I never checked: a gate count compared across two definitions, and electrical checks that were never run |
| What would you do next? | Run each setup several times with the same model to separate structure from model, and fix the input network so throughput gets near the paper's |
| When would you still use agents? | When things must run at the same time and talk to each other in tight loops. The paper says the same. A sequential flow with a human checking each step is a folder |

---

## 15. Reproduce it

The tools live in a container; paths are in [`_config/toolchain.md`](_config/toolchain.md).

The layout configs and run logs keep the absolute paths of the original run, with the home folder
shown as `/home/user`. To rebuild from a clone, point them at your copy first:

```bash
grep -rl /home/user/amir/Auto-EDA-v2 stages | xargs sed -i "s|/home/user/amir/Auto-EDA-v2|$PWD|g"
```

```bash
# RTL: all 50 bit-exact tests in parallel, about 3 minutes
tools/regress.sh

# Harden the PE (defaults: 140 x 140 µm, metals 2-6)
tools/orfs.sh $PWD/stages/03_blocks/output/pe/config.mk $PWD/work/orfs/pe 16 generate_abstract

# Build the full chip (defaults reproduce the final trial cG)
tools/orfs.sh $PWD/stages/04_chip/output/config/config.mk $PWD/work/orfs/chip 32 finish
```

Where to look:

| To see | Open |
|---|---|
| What the agent did and when | `stages/*/output/RUNLOG.md` |
| Every layout trial and why it was kept or dropped | `stages/03_blocks/output/pe/trials.md`, `stages/04_chip/output/trials.md` |
| Final measured numbers, each with its source file | `stages/05_signoff/output/metrics.json` |
| The signoff report | `stages/05_signoff/output/report.md` |
| Test results | `stages/02_rtl/output/verify.md` |
| What it learned | `_config/lessons.md` |

To try the method on another chip, replace `input/eyeriss_brief.md` with a new brief and start a
fresh session in this folder. Don't let that session read this README; it describes a past run
and would leak its answers.

---

## 16. Sources

- J. Van Clief and D. McDermott, "Interpretable Context Methodology: Folder Structure as Agent
  Architecture," arXiv:2603.16021, 2026. [arxiv.org/html/2603.16021](https://arxiv.org/html/2603.16021).
  Reference repo: [RinDig/Interpretable-Context-Methodology-ICM-](https://github.com/RinDig/Interpretable-Context-Methodology-ICM-)
- J. Van Clief, video on files and folders instead of agents,
  [youtube.com/watch?v=KLRIjQHptxo](https://www.youtube.com/watch?v=KLRIjQHptxo)
- Y.-H. Chen, T. Krishna, J. S. Emer, V. Sze, "Eyeriss: An Energy-Efficient Reconfigurable
  Accelerator for Deep Convolutional Neural Networks," *IEEE JSSC*, vol. 52, no. 1, pp. 127–138,
  2017, [doi:10.1109/JSSC.2016.2616357](https://doi.org/10.1109/JSSC.2016.2616357). Table IV is
  the chip specification
- Y.-H. Chen et al., Eyeriss, ISSCC 2016,
  [slides](https://eems.mit.edu/wp-content/uploads/2016/02/eyeriss_isscc_2016_slides.pdf) (chip spec
  on slide 38)
- Y.-H. Chen et al., "Eyeriss v2," [arXiv:1807.07928](https://arxiv.org/abs/1807.07928); its
  comparison table lists the original Eyeriss at 1,176k gates
- N. F. Liu et al., "Lost in the Middle: How Language Models Use Long Contexts," *TACL*, 2024
- v1: [github.com/amir-ghz/Auto-EDA](https://github.com/amir-ghz/Auto-EDA)
