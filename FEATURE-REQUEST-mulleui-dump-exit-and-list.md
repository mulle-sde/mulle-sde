# FEATURE REQUEST: `mulle-sde run` frame-dump option, sparse lists and agent-safe timeout

## Summary

The `MulleUIPureWindow` companion request
`FEATURE-REQUEST-frame-dump-exit-and-list.md` (in the `MulleUIPureWindow`
checkout) adds core support for:

- `UIPureWindowDumpFrameAtFrame=20,40,60,160` (sparse lists, mixed with ranges)
- `UIPureWindowExitAfterDump=YES` (exit after the last selected dump frame)
- selector precedence over `UIWindowDebugDumpFrameToFile`

The runner `mulle-sde/src/mulle-sde-run.sh` only exposes a subset of this and
has a timeout trap. This request covers the runner side (part D of the
companion request).

## Problem

`mulle-sde-run.sh` currently:

1. Has `--mulleui-dump-frame` (maps to `UIPureWindowDumpFrameAtFrame`, no stop)
   and `--mulleui-dump-frames a..b` (derives a fast-forward, dumps the range and
   sets `UIPureWindowMaxRenderedFrames` to stop).

2. Does **not** offer `--mulleui-exit-after-dump`, so there is no way to make a
   plain `--mulleui-dump-frame 20` run stop on its own. With `-t 0` it runs
   forever; with the default timeout it writes whatever it can until the
   timeout fires.

3. Does **not** parse a sparse list. `--mulleui-dump-frames 20,40,60` is not
   understood (`OPTION_MULLEUI_DUMP_FROM`/`_TO` split on `[.-]`).

4. Has a timeout trap: `MULLE_SDE_RUN_TIMEOUT` defaults to 10 seconds,
   `--mulleui-frames` implies timeout 0, but dump modes do not. The documented
   `--mulleui-frames 30 --timeout 60` example makes every capture wait 60s.

## Evidence

Measured in the Galaga project with `MULLE_SDE_RUN_TIMEOUT=10`:

```text
--mulleui-dump-frames 20..20 -t 0
  -> 1.12s, one PNG, exit 0

--mulleui-dump-frame 20            (default timeout)
  -> 10.57s, 43 PNGs, timeout error

--mulleui-dump-frame 20 -t 0       (external 10s bound)
  -> 10.00s, 41 PNGs, still running
```

The 43 PNGs are the global dump flag writing every frame (core precedence bug,
fixed in the core now). The singular form did not exit (needs this runner
change + `UIPureWindowExitAfterDump`).

## Proposal

### A. `--mulleui-exit-after-dump`

Set `UIPureWindowExitAfterDump=YES` in the run environment. Use with `-t 0`:

```sh
mulle-sde -DUIWindowDebuggingFlags=0x08000000 run \
  -t 0 \
  --mulleui-dump-frame 20 \
  --mulleui-exit-after-dump \
  --mulleui-trace-off
```

Also add `--no-exit-after-dump` / `--no-mulleui-exit-after-dump` to override the
agent default (see D).

### B. Sparse lists in `--mulleui-dump-frames`

Accept comma-separated absolute frames and ranges, and translate each token
into the core's presented-frame numbering when `--mulleui-fast-forward` is
used:

```sh
mulle-sde -DUIWindowDebuggingFlags=0x08000000 run \
  -t 0 \
  --mulleui-dump-frames 20,40,60,160 \
  --mulleui-exit-after-dump \
  --mulleui-trace-off
```

Rules (mirror the core parser):

- absolute frame numbers as given on the CLI; ranges `a..b` or `a-b`;
- mixed list such as `20..40,100,160`;
- the runner derives the skip (min absolute frame - 1, unless an explicit
  `--mulleui-fast-forward` is given) and rewrites the selection to presented
  frames, the same way `a..b` is handled today;
- invalid/empty tokens are ignored with one warning;
- set `UIPureWindowMaxRenderedFrames` to the last selected presented frame so
  the run stops (existing behaviour for `a..b`, extended to lists).

### C. Selector precedence is a core concern

No runner change needed for the "43 PNGs for one requested frame" behaviour
once the core fix lands. The runner should keep passing both
`UIPureWindowDumpFrameAtFrame` and `UIWindowDebugDumpFrameToFile` when the user
asks for both; the selector wins in the core.

### D. Agent-safe default

For agent/vibecoding runs, when a dump selector is present, make the safe path
the default:

- default timeout 0, not `MULLE_SDE_RUN_TIMEOUT`;
- exit after the last selected dump (`UIPureWindowExitAfterDump=YES`);
- explicit `--timeout N` or `--no-exit-after-dump` overrides.

That turns the common agent command into a bounded, fast operation:

```sh
mulle-sde -DUIWindowDebuggingFlags=0x08000000 run \
  --mulleui-dump-frames 20,40,60 \
  --mulleui-trace-off
```

No `--timeout 60`, no 10-second default, no manual `-t 0` required for the
agent. Humans keep the current behaviour unless they opt in (e.g. gate on
`MULLE_VIBECODING=YES`, as `--mulleui-frames` already does).

## Acceptance criteria

1. `--mulleui-dump-frame 20 --mulleui-exit-after-dump -t 0` writes one PNG and
   exits after frame 20.
2. `--mulleui-dump-frames 20..40` writes 21 PNGs and exits after frame 40
   (unchanged).
3. `--mulleui-dump-frames 20,40,60` writes exactly three PNGs and exits after
   frame 60.
4. `--mulleui-dump-frames 20..40,100,160` writes 21 + 1 + 1 PNGs and exits
   after frame 160.
5. Invalid list tokens are ignored with one warning; no abort.
6. With `--mulleui-fast-forward` also given, absolute CLI frames are translated
   to presented frames before being handed to the core.
7. Agent default: `mulle-sde run --mulleui-dump-frames 20,40,60` (vibecoding)
   uses no wall-clock timeout and exits after the last dump.
8. `mulle-sde run --help` documents `--mulleui-exit-after-dump`, list syntax
   for `--mulleui-dump-frames`, and the timeout interaction.
9. Unset selector behaviour is unchanged.

## Related

- `MulleUIPureWindow/FEATURE-REQUEST-frame-dump-exit-and-list.md` (core part
  A/B/C, implemented)
- `MulleUIPureWindow/FEATURE-REQUEST-gameloop-fast-forward.md`
- `mulle-sde/src/mulle-sde-run.sh` (`--mulleui-*` options, timeout defaults)
