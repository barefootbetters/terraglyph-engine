---
layout: default
title: "Pre-flight: WP-146 M2, second attempt (2026-12-06)"
---

# Pre-flight: WP-146 M2, second attempt, with the pointer sweep

### Header

- **WP:** `WP-146`
- **Title:** An AI agent that plays *Showdown*, and records it: M2 again, with the pointer sweep
- **Pre-flight date:** 2026-12-06
- **Targets generation(s):** Gen 1
- **Targets disc(s):** Showdown

### Pre-flight intent

> Validating readiness for the second M2 attempt: the pointer sweep that the
> first attempt's report asked for, tested on the Saloon where that attempt
> stopped, then one autonomous run from a new game toward the credits, with
> its test report and, if it reaches the credits, the clean Full-Gameplay MP4.
> Not changing the engine, the game data or the decisions D1–D6.

### Dependency check

Read from `WORK_INDEX` on 2026-12-06.

| Prereq | Status in `WORK_INDEX` | Locked on | Notes |
|---|---|---|---|
| WP-079 *Showdown* closeout, playable to the credits | ✅ GO | 2026-11-22 | The engine plays the game through. |
| WP-010 the fork and its debug channels | ✅ Done | 2026-11-13 | The `input` channel logs the cursor the game draws as the pointer comes onto something (`hover …, cursor …`). |
| WP-146 M2, first attempt | ✅ reported (#405) | 2026-12-06 | Stopped in the Saloon: the keys are hidden hotspots. |

### Repo + engine + disc state

- [x] Working tree: branch `claude/wp-146-room-search` from `main` at
  `cc7b473` (#405). No engine code changes, so no fork worktree.
- [x] **The engine, pinned:** the same copy as the first attempt,
  `%LOCALAPPDATA%\terraglyph-agent\engine-m2\scummvm.exe`, SHA-256
  `e9244209719bdbf4330b68a573165e961747aeb74331a67773fc46261eca59cd`
  (rechecked 2026-12-06).
- [x] **The game data:** `C:\pcloud\scooby-engine\wp-085-showdown-copy\scooby`, read only.
- [x] **The voice table (D6):** `C:\pcloud\scooby-engine\agent-data\showdown-voice-text.json`.
- [x] **Credential:** `ANTHROPIC_API_KEY` in the User environment.

### What changes in the agent

- **The pointer sweep** (`Find-TgCursorSpots`): once a scene has gone
  `-StuckSteps` (8) steps with nothing new, the pointer is moved over the whole
  scene in a 16-pixel grid with posted mouse moves (no clicks), and the model is
  told where the cursor changes shape and whether it has clicked there since.
  It runs again in a scene only after something new has happened there.
- **Why it can work:** in the engine, the Saloon's hotspots 3–8 (behind three
  of which the keys are) show no cursor while Artie is gagged and the open hand
  once Velma has taken the gag off (`saloon_rooms.cpp`, the gag). A player
  feeling around with the mouse finds them; so can the sweep.
- **What the model sees:** the cursor's shape in words (open hand, an exit
  arrow and its direction, Scrappy wiggling), a point on each spot and its
  extent. The cursor's name comes from the engine's input log, the same log
  the verifier already reads; the hovered objects' names are not shown to the
  model (they are in `sweeps\step-NNN.json` for the report). Diagnostics stay
  off; the run is plain autonomous play.
- **The engine log is read from where the last read stopped**, not whole each
  time: the sweep reads it every 15 ms.

### The run

First the sweep on its own, on the first attempt's Saloon checkpoint
(`checkpoints\232-P12_Saloon`), compared against a slower sweep. Then:

```powershell
pwsh tools/agent/Invoke-AgentPoc.ps1 -GamePath C:\pcloud\scooby-engine\wp-085-showdown-copy\scooby `
  -ScummvmExe $env:LOCALAPPDATA\terraglyph-agent\engine-m2\scummvm.exe `
  -Backend api -Steps 5000 -MaxMinutes 360 -Label m2b
```

Same bounds as the first attempt: `-StuckAbortSteps 40`, `-MaxRestarts 3`,
`-SegmentMinutes 30`, `-MinFreeGB 5`; Opus 5.5 at low effort (medium while
stuck); new game from Sign In; no file-backend step, no walkthrough.

### Scope lock

**Allowed paths:**

```
tools/agent/**
docs/reference/ai-gameplay-agent.md
docs/reference/pre-flight-WP-146-m2b-2026-12-06.md
docs/work-packets/WP-146-ai-gameplay-agent.md
docs/work-packets/WORK_INDEX.md
```

**Forbidden:** the game data and anything derived from it (frames,
recordings, sweeps, saves stay in `C:\pcloud\scooby-engine\`, outside git);
`engines/terraglyph/**`; the fork; `docs/formats/**`.

**Exit check:** `git diff --name-only origin/main..HEAD` lists only allowed paths.

### Risk review

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| A sweep point is credited with the cursor of the point before (the engine answers late) | med | med | Tested against a slower sweep on the Saloon before the run; each sweep's points are kept. |
| The sweep runs while the game holds input and finds nothing | med | low | No hover line at all means the game didn't answer: it isn't kept, and it is tried again four steps later. |
| Sweeps eat play time | med | low | One per scene until something new happens there, about a minute each; they fall in the thinking pauses the edited copy cuts. |
| The next hold-up is a mini-game or a drag, not a hidden hotspot | high | high | The report says where and why; no guided step is added. |
| Cost runs on with no progress | med | med | Stuck abort at 40 steps, six-hour cap; cost in the report. |
| Copyright leak into git | low | high | Everything from the game stays under `C:\pcloud\scooby-engine\`; the exit check covers it. |

### Verdict

- [x] **READY TO EXECUTE** once the Saloon sweep test passes.

Reviewer: Claude (WP-146 session), on Jeff's go for the room search and M2 again (2026-12-06)
Date: 2026-12-06

## After execution — lessons learned

Run `20261206-192625-showdown-m2b` ([report](ai-gameplay-agent.md#m2b-run)).

- **The sweep did its job in play.** It found the Saloon's hidden hotspots and
  the agent freed Artie at 28 minutes, where M2 stopped. The risk table's
  "the next hold-up is not a hidden hotspot" is what happened: after Pie-Noon
  (80 minutes) the agent circled 18 rooms for 50 minutes without moving the
  story on.
- **The stuck abort never fired.** New lines kept arriving (171, the last at
  step 519), so the longest spell with nothing new was 16 steps, never 40. The
  six-hour cap was the only bound left; Jeff had it stopped by hand at 128
  minutes ($10.41).
- **The sweep was dearer than the risk table said.** About 116 s each, not
  "about a minute", and 24 of them (43 minutes). The pre-flight said "one per
  scene until something new happens there"; the code re-swept after something
  new happened *anywhere*. Both fixed: 76 s with the same spots (the engine
  answers in 30 ms typically, 61 ms at the 99th percentile), and a re-sweep
  only after a new scene in that room.
- **Stopping by hand lost the close-out.** Killing the process skipped
  `report.json` and the joined video; the audio was ended through the
  recorder's stop file, the last video segment remuxed with its timestamps
  kept, and `Join-RunRecording.ps1` run by hand. A `stop-run` file in the run
  folder now ends a run cleanly.
- **Click marks** (`Add-ClickMarks.ps1`, added during the run) give
  `gameplay-edited-marked.mp4`. It is an overlay, so it is a viewing copy;
  the clean copy of exit criterion 7 would be the unmarked edited video.
