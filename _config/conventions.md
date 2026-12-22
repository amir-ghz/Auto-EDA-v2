# Conventions (every stage)

## Logging: this run is an experiment, and the logs are its data
- Each stage keeps `output/RUNLOG.md`, one line per event:
  `ISO-8601 time | event | detail`. Events: `stage_start`, `stage_end`, `tool_run`
  (command, work dir, cores, wall time, result), `failure` (symptom), `fix` (what changed and
  where), `decision` (choice and reason), `human` (what the human asked or changed).
- Never delete RUNLOG lines. Correct a wrong line by adding a new one.

## Measurement
- Report every number with the file it was read from. Never quote a number no tool reported.
- Numbers measured at 45 nm stay labeled 45 nm. A comparison with another process node is
  labeled "scaled" and shows the formula.
- Keep published values, measured values and scaled values in separate columns.

## Long jobs
- Anything longer than a few minutes runs detached: `setsid nohup <cmd> > <log> 2>&1 &`.
  Put the PID and log path in RUNLOG, then poll the log.
- Stop a job only by its explicit PID after checking `ps`. Never kill by name pattern.
- Build trees live under `work/`. Copy only small results (configs, reports, abstracts, PNGs)
  into `output/`. Files over 50 MB stay in `work/`.

## Git
- Commit at the end of each stage: `stage NN: <one-line summary>`.
