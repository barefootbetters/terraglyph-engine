---
layout: default
title: "WP-146: An AI agent that plays Showdown, and records it"
---

# WP-146: An AI agent that plays *Showdown*, and records it

**Status:** 🚧 In Progress. Stage 1 (investigation) and Stage 2
(recommendation) are written up in
[An AI agent that plays *Showdown*](../reference/ai-gameplay-agent.md). Stage 3
(proof of concept) ran on 2026-12-05 with the file backend, labelled assisted:
launch, capture, four validated actions, engine-log verification and a
107.7 s MP4 with game audio, checked with ffprobe. **Waiting on Jeff's
[decisions](#decisions) and an API credential** before M1.
**Phase:** 5 (polish & distribution).
**Depends on:** *Showdown* playable to the credits ([WP-079](WP-079-showdown-closeout.md),
[WP-080](WP-080-suspect-board-exit.md)); the debug log's input and script
channels ([WP-010](WP-010-scummvm-scaffold.md), [WP-130](WP-130-debug-tools.md)).
**Unblocks:** the first logged start-to-credits *Showdown* run (the beat table
in [EC-006](../execution-checklists/EC-006-showdown-playthrough.md) was never
logged); demo footage of the engine.
**Companion EC:** none yet. M2 (the full run) gets one if the run sprawls.
**Pre-flight:** not required for Stages 1–3 (tooling outside the engine, no fork
change). Required before M2.
**Targets generation(s):** Gen 1, *Showdown* only. The generic half is written to
take other TerraGlyph games later; no other game is supported yet.
**Estimated effort:** M1 a day once the credential exists; M2 several sessions,
most of it run time.

---

## Goal

An agent, separate from the engine, that plays *Showdown* the way a player
does: it looks at the game window, decides one action, acts, and checks the
result. A recorder captures the session as video with the game's own audio.

- **M1:** about five minutes of agent-controlled play with synced audio and video.
- **M2:** a complete start-to-credits recording, with a test report.

## Background

The engine runs *Showdown* to the credits (Jeff's firsthand run, 2026-11-22),
but no run has been logged beat by beat. The engine has no live control channel;
it does have a debug log of input and room events, an autosave at each game room,
and a window that takes posted mouse messages. The
[investigation](../reference/ai-gameplay-agent.md#stage-1-whats-there) sets out
what is verified and what is assumed.

## Scope

**In scope:**

1. Stage 1 and 2 write-up ([done](../reference/ai-gameplay-agent.md)).
2. Stage 3 proof of concept in `tools/agent/` (done, assisted run).
3. **The agent proper:** an event-driven verifier (wait on the engine log, not a
   fixed delay), playthrough memory (rooms seen, items, what was tried where),
   stuck detection (no room change, no new hit, the same frame for N steps) and
   recovery (other targets, then the last checkpoint), checkpoints from the
   engine's own autosave (copy `<target>.NNN` after each `player … saved` line;
   restore with `--save-slot`).
4. **Run modes** in every log line and report: `autonomous`, `assisted` (each
   human or out-of-loop step logged as an intervention) and `guided` (a supplied
   walkthrough, named in the report). Plus a `diagnostics` flag that lets the
   model see engine object names and state, also labelled.
5. **Recording:** continuous and segmented (one master pair per segment, so a
   crash loses one segment), masters kept as recorded. An optional edited copy may
   shorten long pauses while the model thinks; it never adds, removes or reorders
   an action.
6. **M1** run and its measured cost per hour.
7. **M2** run attempt and a test report: times, action count, room transitions,
   recoveries, interventions, where it stopped and why.
8. A clean copy named `Scooby-Doo-Showdown-in-Ghost-Town-Full-Gameplay.mp4`:
   no debug overlay, no local paths, no agent text on screen.

**Out of scope:**

- Any change to the engine or the game data. If an engine-side live channel
  turns out to be needed (for example for drags), that's its own engine WP.
- Other games. The generic module stays game-neutral; profiles for other games
  come with their own WPs.
- Uploading anywhere. Publishing the footage is Jeff's decision, made apart from
  this WP.
- Anything that bypasses copy protection; the engine reads the user's own data.

## Execution

| Stage | Output | Status |
|---|---|---|
| 1. Investigation | [Report §Stage 1](../reference/ai-gameplay-agent.md#stage-1-whats-there) | ✅ |
| 2. Recommendation | [Report §Stage 2](../reference/ai-gameplay-agent.md#stage-2-recommendation): Option C, Opus 5.5, FFmpeg plus the audio helper | ✅ written, ⏳ Jeff's decisions |
| 3. Proof of concept | `tools/agent/`, run `20261205-165453-showdown-poc` ([result](../reference/ai-gameplay-agent.md#poc-run)) | ✅ assisted run; API backend unrun |
| 4. Agent proper | verifier, memory, stuck detection, checkpoints, modes | ☐ |
| 5. M1 | five minutes autonomous, measured cost | ☐ |
| 6. Recording at length | segments, the edited copy | ☐ |
| 7. M2 | full run attempt and report | ☐ |
| 8. Clean copy | the named MP4 | ☐ |

## Decisions

Open, for Jeff (detail in the [report](../reference/ai-gameplay-agent.md#decisions-for-jeff)):

- **D1** Architecture C as built.
- **D2** Model (Opus 5.5 at effort `low` proposed) and the credential on this
  machine (`ant auth login`, or an `ANTHROPIC_API_KEY` User variable).
- **D3** FFmpeg plus the self-built audio helper, rather than OBS.
- **D4** Where the agent lives: here (`tools/agent/`) or the Classics repo
  ([WP-144](WP-144-classics-split.md)).
- **D5** Where runs go (`C:\pcloud\scooby-engine\agent-runs\` proposed).

## Exit criteria

1. ✅ Stage 1 report with each item marked verified or assumed.
2. ✅ Stage 2 recommendation with models, cost per hour, the recorder and limitations.
3. ✅ A PoC run produces an MP4 with a video and an audio stream, checked with
   ffprobe, plus a JSONL log whose every line carries the run mode.
4. ☐ D1–D5 decided and recorded in [DECISIONS](../ai/DECISIONS.md).
5. ☐ M1: an autonomous run of at least five minutes of play, A/V offset measured
   on a known sound-and-picture event, cost per hour measured from `usage`.
6. ☐ M2: a full-run attempt with its test report; the report says plainly where
   it stopped and why, and labels the mode.
7. ☐ The clean MP4, checked for no overlay and no paths.
