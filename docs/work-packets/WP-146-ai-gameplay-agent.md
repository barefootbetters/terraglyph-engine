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
107.7 s MP4 with game audio, checked with ffprobe. D1–D5
[decided](#decisions) 2026-12-05. **M1 done 2026-12-05**
([result](../reference/ai-gameplay-agent.md#m1-run)): 5.7 minutes of
autonomous play on Opus 5.5, $3.91 an hour, sound 47 ms after picture. It
stalled in Town Center because the game directs the player by voice and the
agent can't hear; the game data has no subtitle text. **D6 (2026-12-05): a
local Whisper table** of all 821 voice clips now gives the model the words;
with them, refusals and a scene memory, a second five-minute autonomous run
gave Shaggy the Scooby Snack and reached the street and the Post Office
([rerun](../reference/ai-gameplay-agent.md#spoken-lines-d6-and-the-rerun)).
**Stage 4 agent built 2026-12-05**
([result](../reference/ai-gameplay-agent.md#stage-4-memory-that-goes-stale-stuck-checkpoints)):
memory marked stale after a new scene (the agent retried the refused road
after feeding Shaggy and left Town Center at step 16, not 22), stuck levels,
checkpoints at every autosave with `-ResumeFrom` (verified), and a labelled
`-Diagnostics` flag. **Stage 6 built 2026-12-05**
([result](../reference/ai-gameplay-agent.md#stage-6-recording-at-length-crash-recovery-the-edited-copy)):
recording in segments, a restart from the last checkpoint when the game stops
(tested by killing the engine mid-run), the segments joined into
`gameplay.mp4`, and an edited copy that shortens only the model's thinking
pauses. **M2 attempted 2026-12-06**
([report](../reference/ai-gameplay-agent.md#m2-run)): autonomous, 36 minutes,
257 actions, 13 rooms, $6.94 an hour, no crash; it stopped stuck in the
Saloon, whose three keys are hidden hotspots, and did not reach the credits.
**M2b 2026-12-06** ([report](../reference/ai-gameplay-agent.md#m2b-run)), with
the pointer sweep: autonomous, freed Artie at 28 minutes, 18 rooms by 80
minutes, then circled; stopped by hand at 128 minutes, 522 actions, $10.41, not
the credits. **Record-Play 2026-12-07** (Jeff's call): a person's play
recorded through the same engine and recorder, labelled `human`, with a
chapter at each room ([how](../reference/ai-gameplay-agent.md#recording-a-persons-play)).
**Next:** Jeff records his play to the credits for the clean copy.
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
**Estimated effort:** M2 several sessions, most of it run time, after Stage 4.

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
3. **The agent proper:** an event-driven verifier (done 2026-12-05: it waits
   for the engine log to go quiet with no movie playing), the spoken lines as
   text (M1 showed the game can't be played without them; the data has no
   subtitles), a refused exit reported as such, playthrough memory (rooms seen, items, what was tried where),
   stuck detection (no room change, no new hit, the same frame for N steps) and
   recovery (other targets, then the last checkpoint), checkpoints from the
   engine's own autosave (copy `<target>.NNN` after each `player … saved` line;
   restore with `--save-slot`).
4. **Run modes** in every log line and report: `autonomous`, `assisted` (each
   human or out-of-loop step logged as an intervention) and `guided` (a supplied
   walkthrough, named in the report). Plus a `diagnostics` flag that lets the
   model see engine object names and state, also labelled. A person's own
   play, recorded by `Record-Play.ps1`, is `human`.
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
| 2. Recommendation | [Report §Stage 2](../reference/ai-gameplay-agent.md#stage-2-recommendation): Option C, Opus 5.5, FFmpeg plus the audio helper | ✅ approved 2026-12-05 |
| 3. Proof of concept | `tools/agent/`, run `20261205-165453-showdown-poc` ([result](../reference/ai-gameplay-agent.md#poc-run)) | ✅ assisted run; API backend unrun |
| 4. Agent proper | verifier ✅, spoken lines ✅ (D6), refused exits ✅, scene memory marked stale after a new scene ✅, stuck detection (tell, raise effort, stop) ✅, checkpoints and resume ✅, run modes and diagnostics labels ✅; crash recovery inside a run moves to stage 6 (it needs segments) | ✅ |
| 5. M1 | run `20261205-172513-showdown-m1` ([result](../reference/ai-gameplay-agent.md#m1-run)); A/V test `20261205-174241-avsync-test` ([result](../reference/ai-gameplay-agent.md#av-sync)) | ✅ autonomous, 5.7 min, $3.91/h, 47 ms |
| 6. Recording at length | segments ✅, crash recovery from the last checkpoint ✅ (two kill tests), joined `gameplay.mp4` ✅, the edited copy ✅, API retries ✅ ([result](../reference/ai-gameplay-agent.md#stage-6-recording-at-length-crash-recovery-the-edited-copy)) | ✅ |
| 7. M2 | run `20261206-085012-showdown-m2` ([report](../reference/ai-gameplay-agent.md#m2-run)): stopped stuck in the Saloon at 36 min, not the credits; run `20261206-192625-showdown-m2b` with the pointer sweep ([report](../reference/ai-gameplay-agent.md#m2b-run)): past the Saloon, 18 rooms, stopped by hand at 128 min, not the credits | ✅ attempts and reports; a full run still open |
| 8. Clean copy | the named MP4; `Record-Play.ps1` records a person's play with room chapters ([how](../reference/ai-gameplay-agent.md#recording-a-persons-play)) | ☐ the recording to the credits |

## Decisions

Jeff approved D1–D5 on 2026-12-05, and D6 the same day after M1
([decision log](../ai/DECISIONS.md)):

- **D1** Architecture C as built.
- **D2** Opus 5.5 at effort `low` by default; the credential on the machine,
  never in git.
- **D3** FFmpeg plus the self-built audio helper, not OBS.
- **D4** The agent lives in `tools/agent/` in this repo.
- **D5** Runs go to `C:\pcloud\scooby-engine\agent-runs\`.
- **D6** The spoken lines come from a local whisper.cpp table of the game's
  voice clips, built once; Whisper and the table stay out of git.

## Exit criteria

1. ✅ Stage 1 report with each item marked verified or assumed.
2. ✅ Stage 2 recommendation with models, cost per hour, the recorder and limitations.
3. ✅ A PoC run produces an MP4 with a video and an audio stream, checked with
   ffprobe, plus a JSONL log whose every line carries the run mode.
4. ✅ D1–D5 decided and recorded in [DECISIONS](../ai/DECISIONS.md) (2026-12-05).
5. ✅ M1: an autonomous run of at least five minutes of play (5.67 min, 0
   interventions), A/V offset measured on a known sound-and-picture event (47 ms,
   sound after picture), cost per hour measured from `usage` ($3.91).
6. ✅ M2: a full-run attempt with its test report; the report says plainly where
   it stopped and why, and labels the mode (2026-12-06: autonomous, stopped
   stuck in the Saloon at 36 minutes; M2b the same day with the pointer
   sweep: past the Saloon, stopped by hand at 128 minutes).
7. ☐ The clean MP4, checked for no overlay and no paths.
