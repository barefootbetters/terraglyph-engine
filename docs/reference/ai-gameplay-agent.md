---
layout: default
title: "An AI agent that plays Showdown: investigation and recommendation"
---

# An AI agent that plays *Showdown*: investigation and recommendation

> **Work packet:** [WP-146: An AI gameplay agent and recorder](../work-packets/WP-146-ai-gameplay-agent.md).
> This page is its Stage 1 report (what the engine and the machine offer), its
> Stage 2 recommendation (how the agent should see, decide, act and record),
> and the Stage 3 proof of concept's result.

The goal is an agent that plays *Scooby-Doo! Showdown in Ghost Town* on the
TerraGlyph engine the way a player does: it looks at the screen, decides,
acts, and checks what happened. A recorder captures the session as video with
the game's own audio. Two milestones: **M1**, about five minutes of
agent-controlled play with synced audio and video; **M2**, a complete
start-to-credits recording.

Every finding below is marked **verified** (checked on this machine or in the
source, with how) or **assumed** (inferred, not yet tested).

## Summary

- **The engine already gives an outside program what it needs, with no engine
  change.** It launches from the command line with its own config, logs every
  click, hit, exit and room change to a file, autosaves at each room, and
  takes posted mouse messages in a background window.
- **Recommendation: Option C, the hybrid.** The agent sees screenshots and acts
  with mouse messages, as a player would; the engine's debug log is used only
  to confirm that input landed, that the room changed, and that play hasn't
  stalled. Hidden state (`[Game]` values, clues, the villain) stays out of the
  model's view outside a diagnostics mode.
- **Recording: FFmpeg plus a small helper.** FFmpeg 8.1's `gfxcapture` records
  the game window; a 270-line helper built with the engine's own toolchain
  records the game process's audio through Windows' process loopback. No OBS,
  no virtual audio cable.
- **Model: Claude Opus 5.5 at low effort.** M1 measured **$3.91 per hour of
  play** from the API's own token counts ([costs](#cost-per-hour-of-play)),
  under the $5–12 estimate.
- **The proof of concept ran** the whole loop: launch, capture, decision as
  validated JSON, action, result capture, engine-log verification and a
  recorded MP4 with game audio, checked with ffprobe. Its decisions came
  through the file backend (an operator, not the API), so that run is
  labelled **assisted** ([result](#stage-3-proof-of-concept)).
- **M1 ran autonomous:** 5.7 minutes of play on the API, no interventions, a
  6-minute MP4 with game audio, sound 47 ms behind picture
  ([M1](#m1-run)). It got the game started on its own and then wandered in
  Town Center: **the game gives its directions by voice, and the agent can't
  hear.** The game data has no subtitle text.
- **With the words, it got further.** A local Whisper table of all 821 voice
  clips (D6) now tells the model what each character said. In the same five
  minutes the rerun understood "Not even for a Scooby Snack?", gave Shaggy the
  snack, and reached the street and the Post Office
  ([rerun](#spoken-lines-d6-and-the-rerun)).
- **Stage 4's agent notices change and keeps checkpoints.** Once a new scene
  plays, what it tried before is marked as possibly out of date, so after
  feeding Shaggy it retried the refused road and left Town Center at step 16
  (step 22 before); it is told when it is stuck, and it keeps a checkpoint at
  every autosave that a new run can start from
  ([Stage 4](#stage-4-memory-that-goes-stale-stuck-checkpoints)).
- **Long runs are covered.** Recording comes in segments; if the game stops,
  the agent starts it again from the last checkpoint and tells the model what
  was undone; the segments join into one MP4, and an edited copy shortens only
  the model's thinking pauses ([Stage 6](#stage-6-recording-at-length-crash-recovery-the-edited-copy)).
- **M2 ran autonomous for 36 minutes and stopped in the Saloon.** It reached
  13 rooms in 257 actions at $6.94 an hour with no crash or retry, then spent
  its last 40 steps looking for three keys that are hidden hotspots: nothing
  on screen marks them, and every exit is refused until they are found. It
  did not reach the credits ([M2](#m2-run)).
- **M2b, with the pointer sweep, got past the Saloon but not much further.**
  The sweep found the hidden keys and the agent freed Artie in 28 minutes, then
  reached 18 rooms by 80 minutes and circled for the next 50 without moving
  the story on. It was stopped by hand at 128 minutes, $10.41, not the credits.
  A player who knows the game finishes in about 45 minutes; what the agent
  lacks now is knowing where to go, not seeing what's there ([M2b](#m2b-run)).
- **For the clean copy, a person plays.** `Record-Play.ps1` records a
  person's play through the same engine and recorder, labelled `human`, with a
  chapter at each room for YouTube and in the MP4
  ([recording a person's play](#recording-a-persons-play)).

## Stage 1: what's there

### How *Showdown* launches and runs on Windows 11

| Finding | Status |
|---|---|
| The engine is ScummVM with the `terraglyph` engine, built in the fork at `C:\dev\scummvm` (branch `scooby-engine`). The build used here is `scummvm.exe` of 2026-11-30. | Verified: file on disk, ran it. |
| It needs the MSYS2 UCRT64 runtime DLLs on `PATH` (`C:\msys64\ucrt64\bin`), or it exits with 0xC0000135. Release bundles collect them (`Make-Release.ps1`). | Verified: the agent sets `PATH` for the child process only. |
| `scummvm.exe --detect --path=<game dir>` identifies `terraglyph:showdown`. The agent uses an extracted copy of the disc (`Scooby.exe` MD5 `a7a84eb0…`, `TGIFILE.ART` 144,592,896 bytes, `object.ini` `42db419b…`, as the engine logs at start). A mounted ISO works the same way. | Verified: detect output and the engine log. |
| A config file of the agent's own (`--config=`) holds one target, `showdown`, with `enable_unsupported_game_warning=false`. Without that key the `ADGF_TESTING` warning dialog blocks an unattended start. Saves go to the run folder (`savepath`), so the agent never touches the user's `scummvm.ini` or saves. | Verified: launched this way four times. |
| The window opens at 960×720 for the 640×480 game (1.5×, no letterbox). | Verified: client rect 960×720, engine log `Setting 960 x 720`. |
| From launch, the title sequence plays two movies (BK 27, BK 28) and the title, then the Sign In board takes input about 30 s in. | Verified: engine log, `room ROOM_Sign_In` at +30 s. |
| Other ScummVM processes can be running at the same time (another session had two Carmen builds open during this work); the agent tracks its own by PID and window handle and touches nothing else. | Verified. |

### How input is handled

| Finding | Status |
|---|---|
| The game is mouse-only in play. The engine turns ScummVM mouse events into `handleMouse()` / `handleRelease()`; a click hit-tests the room and dispatches to the room class, the toolbar, an exit or a clickable (`terraglyph.cpp` ~380–435). Keys are used on the Sign In board (typing a name) and by the debug console. | Verified: source. |
| **Posted window messages work in a background window.** `WM_MOUSEMOVE`, `WM_LBUTTONDOWN` and `WM_LBUTTONUP` posted to the SDL window land exactly: three posted clicks at client (632,572) logged `click at 421,381 on 19 OBJ_SIGN_IN_CHARACTERS` and typed "JJJ" on the board. The real cursor never moves and the window needn't be in front. | Verified: engine log and a frame. |
| The three messages have to be queued together. Posted one at a time, SDL sees the move as an enter, then (because the real cursor is elsewhere) a leave that snaps its pointer to the window edge before the press arrives: the click logged at `639,0`. Queued back to back, the press is handled first. After each click the game's pointer still snaps to the edge. | Verified. |
| Drags (the bone jigsaw, the clock hands, Brad's armour) post a press, a run of moves and a release. Whether SDL's mouse capture holds through a posted drag in a background window is **not tested**. | Assumed. |
| Posted key messages (`WM_KEYDOWN`/`WM_KEYUP`) for Enter, Escape, letters: **not tested**; SDL may need keyboard focus. Clicking the board's letters covers the Sign In without keys. | Assumed. |
| `SendInput` (moving the real cursor) would also work, but takes over the machine's mouse and needs the window in front. Not used. | Assumed. |
| The engine's own `test_script` key plays `move`, `click`, `down`, `up`, `type`, `key`, `wait`, `shot`, `save`, `load` steps inside the engine, but it is read once from the config at start. It suits scripted regression runs, not a live agent. | Verified: `runTestScript()`, `terraglyph.cpp` ~436–515. |

### What the engine exposes

The engine has no IPC, socket or API for an outside program. What an outside
program can read is the debug log (`--debugflags=input,script,audio --debuglevel=1
--logfile=<path>`), which is written as play happens and can be read while the
game runs.

| Fact | Where it shows | Status |
|---|---|---|
| Where each click landed, and what it hit | `click at X,Y on <sprite> <OBJ_NAME>` | Verified |
| What the pointer is over, and the cursor shown | `hover <sprite> <OBJ_NAME>, cursor <ANIM_…>` | Verified |
| An exit taken, and where it goes | `exit <label> clicked: going to <ROOM_…>` | Verified: source line `terraglyph.cpp:574` |
| The room that has come up | `room <ROOM_…>: opening '…'` | Verified |
| Movies | `Playing movie (N)`, `movie (N) ended after …` | Verified |
| The autosave at each game room | `player <NAME> saved in slot N: No error` | Verified: source `terraglyph.cpp` ~1677–1688 |
| The end of the game | `credits: the game is over for <NAME>` | Verified: source `options_rooms.cpp:357` |
| Room-class events (Sign In, the board, mini-games) | per class, for example `sign in: Shaggy asks for a name` | Verified |
| The cursor's position | On screen only after a hover; the screenshots are taken without the OS cursor. | Verified |
| Hotspots and objects | The `hits at X Y` console command and the hit overlay show what `hitTest()` reaches; the overlay is drawn into the frame. | Verified: [debug tools](debug-tools.md) |
| Dialogue | Lines are logged by clip name (`Sign_In.SHAGGY.Type_Name_Idle`), not as text. The text strings are in `Scooby.eng`. | Verified |
| Inventory, clues, `[Game]` progress values, the villain | Through the console (`inv`, `clues`, `game`, `profile`) and the ImGui panel; not in the play log. | Verified |
| Save and load | The profile saves to `<target>.NNN` in the save path as each game room starts; `--save-slot=N` loads a slot at launch; the Sign In board loads a saved player by name. | Verified: source; slot restore log-captured 2026-11-23 ([WP-079](../work-packets/WP-079-showdown-closeout.md)) |

### Debug, screenshot, test and automation hooks

| Hook | Use for the agent | Status |
|---|---|---|
| Debug log (`--logfile`, channels `input`, `script`) | Verification and stall detection, read-only | Verified |
| `test_script` config key | Scripted setup and regression runs; not live control | Verified |
| Debug console (Ctrl+Alt+D) | Hand checks; typed in the window, so not driven by the agent | Verified |
| ImGui panel (`--debugflags=imgui`) | Hand checks; it reads SDL's events, so `test_script` can't click it ([the panel](debug-tools.md#the-imgui-panel)) | Verified |
| Alt+S screenshot | Writes a BMP at the window's size to `Pictures\ScummVM Screenshots`; the agent captures the window itself instead | Verified |
| `--debuglevel=11` self-test | Checks every room, exit and movie; slow (decodes every movie) and not play | Verified |
| ScummVM's event recorder | Not in this build (`config.h` has `#undef ENABLE_EVENTRECORDER`). It records and replays input events; it isn't a video recorder. | Verified |

### Can the current build reach the ending?

**Yes, by Jeff's firsthand play; no logged start-to-credits run exists.** Every
game class in *Showdown*'s audit is ported (WP-056), the suspect-board soft-lock
was fixed (WP-080), and Jeff live-verified a run to the end credits on the fixed
build (2026-11-22, [EC-006](../execution-checklists/EC-006-showdown-playthrough.md)).
The beat-by-beat table there stays unticked because no continuous run was logged.
A full agent run (M2) would be that log.

*Status: verified that the code paths exist and that Jeff reached the credits;
not verified by a logged run.*

### Missing capabilities, constraints, dependencies, risks

**Missing (and built here):**

- A way to capture the game window without moving it to the front: FFmpeg
  `gfxcapture` by window handle (verified: a clean 960×720 client-area frame,
  about 1.1 s per single-frame capture including FFmpeg's start-up).
- Game-only audio. FFmpeg has no per-application audio capture on Windows. The
  helper `app-audio-capture.exe` does it with Windows' process-loopback API
  (verified: an 8-second capture of the running game held 777 audio packets at a
  mean of −19.5 dB, the Sign In music).
- A structured action interface and its validator (verified: the validator
  refuses out-of-frame clicks, unknown verbs, unlisted keys, out-of-range
  confidence, and missing or extra fields).

**Missing (later stages; memory, stuck detection, checkpoints and the
diagnostics flag have since been built, see [Stage 4](#stage-4-memory-that-goes-stale-stuck-checkpoints),
and segmented recording, crash recovery and the edited copy, see
[Stage 6](#stage-6-recording-at-length-crash-recovery-the-edited-copy)):**
the full-run report ([WP-146](../work-packets/WP-146-ai-gameplay-agent.md)).

**Constraints:**

- The game window must stay restored (not minimized): capture of a minimized
  window returns no frames, so the agent restores it (without the focus)
  before each capture. It may be covered by other windows. *(Assumed for
  the covered case; WGC captures the window's own surface.)*
- One click is one press and release with no hover in between, so the agent
  never sees the rollover cursor that a player sees before clicking. The model
  has to judge targets from the picture.
- The debug log has one-second timestamps.
- Showdown's villain and clue draws are random per new game. Two runs won't
  play the same unless `random_seed` is set in the config (the self-test uses
  this).

**Dependencies:** the fork build and the UCRT64 runtime; the game data (an
extracted copy or the mounted ISO); FFmpeg/ffprobe 8.1 or later (installed via
WinGet); MSYS2 UCRT64 `g++` to build the helper (already used for the engine);
PowerShell 7; an Anthropic API credential (an `ANTHROPIC_API_KEY` User
environment variable on this machine since 2026-12-05).

**Risks:**

- **Vision play may stall in places a screenshot doesn't explain**: hidden
  hotspots, timing mini-games (the whistle bells, the horseshoes, Pie Noon), and
  drags. Stuck detection and recovery from the last checkpoint is the answer;
  some spots may still need an assisted step, which the run report would show.
- **Run length and cost**: a full playthrough could take several hours of agent
  time.
- **A/V sync drift on long runs**: under a millisecond a minute over five
  minutes, within that test's noise; up to 130–220 ms over four hours if real,
  which segmented recording bounds ([A/V sync](#av-sync)).
- **The build used is the shared base clone's exe.** Another session rebuilding
  `C:\dev\scummvm` mid-run would replace it under the agent. A long run should
  copy the build to the run folder first.

## Stage 2: recommendation

### The three options

| | A: vision only | B: engine-assisted | C: hybrid |
|---|---|---|---|
| Sees | Screenshots | Engine state (room, objects, flags) | Screenshots |
| Acts | OS mouse/keys | Engine commands (`room`, `give`, script verbs) | Posted mouse messages |
| Checks results | Next screenshot only | Engine state | Screenshot, plus the debug log for input, room changes and stalls |
| Engine change needed | None | A live command channel into the engine (none exists) | None |
| Honest as "the AI played it" | Yes | No: it can read the answers and set state | Yes, as long as hidden state stays out of the model's view |
| Robustness | Can't tell a missed click from a click that did nothing | High | Knows when a click missed, when a room changed, when nothing has happened for a while |

**Pick C.** The engine supports it as it stands: posted input works and the
debug log carries exactly the verification facts C needs, while B would need a
new live channel in the engine and makes the footage a demo of a script, not of
play. A is C without the log, and gives up the cheap reliability.

What the model sees in normal play is the screenshot plus a verification
summary: whether the click registered, whether it hit something, the room
before and after, whether a movie played. Object names, `[Game]` values, clues
and the villain stay out unless the run is started in **diagnostics** mode,
which every log and report labels.

### Models

Prices are Anthropic's first-party rates per million tokens (from the
`claude-api` reference, cached 2026-11-03).

| Model | ID | Input | Output | Fit |
|---|---|---|---|---|
| Claude Opus 5.5 | `claude-opus-5-5` | $4 | $20 | **Default.** Strongest vision and planning at a mid price; effort `low` or `medium` per step. |
| Claude Sonnet 5.5 | `claude-sonnet-5-5` | $2 | $10 | Half the cost; worth a measured comparison on the same scenes. |
| Claude Haiku 5.5 | `claude-haiku-5-5` | $0.10 | $0.50 | Very cheap; likely too weak to plan a whole adventure, maybe fine for "is anything still moving?" checks. |
| Claude Fable 5.2 | `claude-fable-5-2` | $8 | $40 | Most capable; for the hard stretches only, if Opus stalls. |

The agent asks for one action per call with structured outputs (the action
JSON schema), sends a 640×480 PNG and a short text history, and caches the
standing instructions. Anthropic's computer-use tool is not needed: it is
built for full desktops, while here the action set is four verbs inside one
window, validated before it's sent.

### Cost per hour of play

**Measured in M1** (run `20261205-172513-showdown-m1`, Opus 5.5, effort `low`):
31 steps in 5.67 minutes of play, **$0.37, or $3.91 per hour** at 328 steps
an hour. Per step: about 930 input tokens (the screenshot and the history),
1,313 cached tokens of standing instructions, 148 output tokens on average
(238 at most), and 2.6 s for the call. Cache reads are priced at the full
input rate in that figure, so it is an upper bound. The history grows with each
step, so a long run's input per step will climb unless the history is trimmed
to a summary (Stage 4's memory).

At that rate a full playthrough of 3–6 hours of agent time would cost about
**$12–25**.

The estimate made before any call ran, kept for comparison. Per step:

- Input: the standing instructions (~1,000 tokens, cached after the first
  call), one 640×480 screenshot (about 400 tokens by Anthropic's
  width×height/750 rule of thumb) and the step history (~500–1,000 tokens).
- Output: thinking plus the JSON, about 500–1,500 tokens at effort `low`.
- Pace: about one step every 10–15 s (capture ~1 s, the model call, the action
  and a settle wait), so **240–360 steps an hour**.

| Model | Per step | Per hour |
|---|---|---|
| Opus 5.5 | $0.015–0.035 | **$5–12** |
| Sonnet 5.5 | $0.008–0.018 | $2.50–6 |
| Haiku 5.5 | under $0.002 | under $0.50 |

A full playthrough at an assumed 3–6 hours of agent time would cost about
**$15–70 on Opus 5.5**. The first M1 run will replace these estimates with
measured token counts (the API backend logs `usage` for every step).

### Recording

**FFmpeg plus `app-audio-capture.exe`.**

- **Video:** FFmpeg's `gfxcapture` source (Windows Graphics Capture) records the
  game window by handle, at up to 30 fps, without the OS cursor or the title bar.
- **Audio:** `app-audio-capture.exe` records only the game process (and its
  children) through Windows' process loopback, at 48 kHz 16-bit stereo, and
  fills any gap with silence by the packets' clock, so the file follows the wall
  clock.
- **Sync:** both masters are anchored to one wall-clock origin. FFmpeg stamps
  video frames with `RTCTIME` as they pass through it; the WAV's sidecar holds
  its first sample's time. `Join-TgRecording` lines them up, cuts to the span
  both cover, and writes a 30 fps H.264/AAC MP4. The masters are kept.
- **Segments:** a long run records in segments, joined into one MP4 at the end
  ([Stage 6](#stage-6-recording-at-length-crash-recovery-the-edited-copy)).

**Why not OBS:** it isn't installed; it does have per-application audio capture,
but driving it unattended means a scene collection, a profile and the WebSocket
interface to set up and keep in step. FFmpeg is already on the machine, and the
helper is one source file built with the toolchain the engine already uses.

**Why not a system loopback:** it records every application's sound (other
sessions' games were running during this work).

### Limitations of this approach

- The model never sees the hover cursor. Rollover changes are the game's main
  hint of what is clickable; the agent depends on the picture instead.
- Timing mini-games may beat a 10–15 s decision loop. They may need a faster,
  narrower loop (a cheaper model, or a short action burst) or an assisted step.
- Video is variable frame rate in the master (frames arrive when the window
  changes) and constant 30 fps in the MP4.
- A/V alignment rests on the two clocks: 47–51 ms sound after picture, under a
  millisecond a minute of drift over five minutes ([A/V sync](#av-sync)).
- **The agent can't hear.** *Showdown* gives its directions in speech, and the
  model sees only the picture ([M1](#m1-run)).
- FFmpeg's window capture only delivers a frame when the window changes, and
  FFmpeg reads its stop key between frames. A recording stopped on a frozen
  game screen may not stop cleanly; the recorder kills FFmpeg after 30 s.

## Stage 3: proof of concept

**Built** in `tools/agent/`:

| File | What it is |
|---|---|
| `TerraGlyphAgent.psm1` | The generic half: runs and their JSONL log, launch, frame capture, the action validator and input, the engine-log reader and verification, the decision backends, recording and muxing, ffprobe checks |
| `games/showdown.psd1` | The *Showdown* half: target, size, ready room, finish event, standing instructions (controls and interface, no walkthrough) |
| `action.schema.json` | The action contract: `observation`, `objective`, `action` (click, drag, key, wait), `target`, `expected_result`, `confidence` |
| `Invoke-AgentPoc.ps1` | The agent run: M1's time cap and cost summary, the spoken lines, per-scene memory marked stale after a new scene, stuck levels, checkpoints and `-ResumeFrom`, `-Diagnostics`, recording segments and restarts after a crash |
| `Join-RunRecording.ps1`, `New-EditedCopy.ps1` | A run's segments joined into `gameplay.mp4` (again on demand), and the edited copy with the thinking pauses shortened (encoded in chunks of 30 kept ranges) |
| `Install-Whisper.ps1`, `Export-VoiceText.ps1` | The local speech-to-text (D6) and the clip-name-to-text table of a game's voice clips |
| `Test-AvSync.ps1`, `native/av-sync-source.c` | The A/V offset test: an SDL2 window that flashes and beeps in the same frame, recorded and measured |
| `native/app-audio-capture.cpp`, `Build-AppAudioCapture.ps1` | The audio helper, and the build of both native helpers |

**Decision backends:** `api` calls the Messages API with the screenshot and the
schema as a structured output (`ANTHROPIC_API_KEY` or `ANTHROPIC_AUTH_TOKEN`);
`file` writes a request and waits for an operator's decision file. A `file`
decision counts as an intervention, so a run that uses it is labelled assisted
and every such step is in the log.

**Running it:**

```powershell
pwsh tools/agent/Build-AppAudioCapture.ps1
pwsh tools/agent/Invoke-AgentPoc.ps1 -GamePath <game dir> -Backend api -Steps 3
pwsh tools/agent/Invoke-AgentPoc.ps1 -GamePath <game dir> -Backend api -Steps 200 -MaxMinutes 5.5 -Label m1
pwsh tools/agent/Invoke-AgentPoc.ps1 -GamePath <game dir> -Steps 200 -MaxMinutes 5 -ResumeFrom <run>\checkpoints\<NNN-room>
pwsh tools/agent/Join-RunRecording.ps1 -RunDir <run>
pwsh tools/agent/Test-AvSync.ps1
```

### PoC run

Run `20261205-165453-showdown-poc`, 2026-12-05, four steps, **file backend, so
labelled assisted, with 4 interventions logged** (one per decision). The
decisions came from Claude Opus 5.5 in the Claude Code session that built the
PoC, reading each captured frame and writing the action JSON; no walkthrough was
used, but this is not the agent's own model loop. The API backend is built and
first ran on 2026-12-05 in [M1](#m1-run).

| Step | Frame showed | Action (game coords) | Engine log | Verification |
|---|---|---|---|---|
| 1 | Sign In, empty name | click 48,370 "letter A" | `click at 49,371 on 10 OBJ_SIGN_IN_CHARACTERS`; "A" in the name field | registered, hit |
| 2 | Name "A" | click 377,370 "letter I" | `click at 377,371 on 18 OBJ_SIGN_IN_CHARACTERS`; name reads "AI" | registered, hit |
| 3 | Name "AI" | click 540,322 "Play barrel" | `click at 541,323 on 43 OBJ_SIGN_IN_PLAY`, `sign in: play as AI`, `signed in as AI, slot 1`, then `room ROOM_Difficulty` 6 s later | registered, hit; **room change missed** (see below) |
| 4 | Difficulty choice | click 106,405 "Spooky EASY" | `click at 107,405 on 3 OBJ_DIFFICULTY_SPOOKY`, `Playing movie (1)`, then Town Center and `player AI saved in slot 1: No error` | registered, hit, movie played |

**The recording, checked with ffprobe** (`poc.mp4`, 13.3 MB):

- duration **107.676 s**;
- stream 0: **H.264**, 960×720, 30 fps;
- stream 1: **AAC**, 48 kHz, stereo; mean level **−22.9 dB**, and
  `silencedetect` (−45 dB, 1 s) finds silence only in the first 2.8 s, while
  the engine starts;
- frames from the file show the TerraGlyph logo movie, the Sign In board with
  "AI" typed by the agent's clicks, and the opening movie after the difficulty
  pick.

The masters are kept beside it: `master-video.mkv` (variable frame rate, video
from 3.37 s after the origin) and `master-audio.wav` (110.1 s, 10,963 packets
from the game process, 0.48 s of silence filled). The run folder also holds
`run.jsonl` (every line labelled `assisted`), the frames before and after each
step, the four request and decision files, the engine log and `report.json`.

**What the PoC found:**

- **Clicks landed within one game pixel of the target** (`49,371` for 48,370):
  the window-to-game mapping rounded the 1.5× scale where it should floor.
  Fixed after the run and re-checked live: targets 48,370, 377,370, 1,1 and
  639,479 now log at exactly those points.
- **Room changes can come seconds after the click.** Sign In plays a leaving
  line before it changes room, so the run's fixed 2-second settle saw no
  change. Fixed after the run: the verifier now also logs the `audio` channel
  and waits until the engine log has been quiet for 1.5 s with no movie still
  playing (at most 90 s). Re-checked live the same day: the Play click read
  `ROOM_Sign_In -> ROOM_Difficulty` after 7.2 s, and the difficulty pick
  waited through the 56-second opening movie to `ROOM_P01_Town_Center`
  (60.5 s).
- **FFmpeg's window capture takes about 3 s to start** and up to a few seconds
  to drain after `q`. The recorder starts before the game is ready and stops
  video before audio, so the audio always covers the video.
- **A/V sync was anchored, not measured,** in the PoC. M1 measured it
  ([A/V sync](#av-sync)).
- **The engine's console output must not go to the agent's stdout**: it
  interleaves with the agent's output and breaks PowerShell jobs. The engine's
  `--logfile` already has it.

### M1 run

Run `20261205-172513-showdown-m1`, 2026-12-05, **autonomous: API backend,
Claude Opus 5.5 at effort `low`, no interventions** (every `run.jsonl` line
says `autonomous`). No walkthrough; the model saw only the screenshot, the
standing instructions, and a one-line history per earlier step.

- **5.67 minutes of play** from the Sign In board (capped at 5.5 minutes; the
  step under way finished), **31 steps**.
- **`poc.mp4`: 370.5 s**, H.264 960×720 30 fps and AAC 48 kHz stereo, mean
  level −19.9 dB. All seven checks passed.
- **Every action valid** (0 rejected); 30 of 31 clicks registered (the other
  step was a `wait`); 24 hit something; 4 room changes; no settle timeouts.
- **Cost: $0.37**, $3.91 an hour ([costs](#cost-per-hour-of-play)).

**What it did.** It typed a name ("SAM"), pressed Play, picked Spooky (easy),
sat through the opening movie, and reached Town Center, where the game
autosaved. In Town Center it tried the road into town (three times), the
buildings, each of the gang, the hint icon, the map, the suspect board and
back, with its confidence falling to 0.3–0.4. At step 18 it chose to wait
because a character was talking. It never left Town Center.

**Why it stalled.** The engine log shows the road was refused five times:
`exit OBJ_P01_TO_P03: the room's class keeps the gang here`, followed each time
by one of the gang saying what to do first. *Showdown* gives its directions,
hints (Scrappy) and story by voice, and the agent sees only the picture. From
the screenshot a refused exit looks like a click that did nothing.

**Subtitles: none in the game data** (checked 2026-12-05). `Scooby.eng` holds
only the program's error messages. `Voice.dat` holds the voice clips and their
names (`Town_Center.100A3_1_SHAGGY`), and `Scooby.exe` holds the scene names,
with no line text anywhere. A text search of every data file for dialogue words
("Zoinks", "Jinkies", "Scooby Snack") found nothing. The search read the files
as 8-bit text; a compressed or UTF-16 store would not show up that way, but the
engine, which plays every clip, has no line text either: it logs only the clip
name.

**What Stage 4 needs from this:**

1. **The words** (done: [D6 and the rerun](#spoken-lines-d6-and-the-rerun)). The only source is the audio itself. Two ways: transcribe
   each clip the engine logs as it plays (from the recorded game audio, or once
   for all of `Voice.dat`, giving a clip-name-to-text table), or send the audio
   to a model that takes it. The `claude-api` reference documents image,
   document and text input to the Messages API and no audio input, so either
   way it means a speech-to-text step: a new dependency, for Jeff to decide.
2. **A refused exit in the verification summary** (done). The player sees the gang
   stay put and hears the objection, so "the exit was refused" is fair to tell
   the model; it isn't hidden state.
3. **Memory** (done: what was tried in each scene, marked stale after a new
   scene; [Stage 4](#stage-4-memory-that-goes-stale-stuck-checkpoints)). The
   one-line history per step didn't say what had been tried where; the model
   repeated the road three times.

### Spoken lines (D6) and the rerun

Jeff chose a local Whisper table ([D6](../ai/DECISIONS.md)).

- **`Install-Whisper.ps1`** fetches the whisper.cpp CPU build (release `b5907`,
  8.7 MB) and the `small.en` model (465 MB, checked against the SHA-256 the
  model repo serves) into `%LOCALAPPDATA%\terraglyph-agent\whisper\`. That is
  outside git and outside the MSYS2 tree the engine builds from; the MSYS2
  package would have added curl, gnutls and about 20 other packages to that
  tree, which ScummVM's configure picks up by itself.
- **`Export-VoiceText.ps1`** reads `Voice.dat` the way `sound_archive.cpp` does,
  writes each clip as 16 kHz mono WAV, and transcribes them all. For
  *Showdown*: **821 clips, 2,132 s of speech, all transcribed**, none empty;
  three Whisper processes side by side took just under an hour on the i9. The
  table is `C:\pcloud\scooby-engine\agent-data\showdown-voice-text.json`,
  outside git because it is derived from the game. Whisper gets ordinary lines
  right ("Like, forget it! I'm not going over there!") and Scooby's own speech
  wrong ("Rottweil!").
- **The runner** gives the model, at each step, the lines heard since its last
  screenshot (speaker and words), including lines spoken while it was
  deciding; says when the gang refused an exit; keeps what was tried in each
  scene and what came of it; and keeps the history to the last eight steps.
  Input per step stayed at about 900 tokens (1,243 at most).

**The rerun** (`20261205-190738-showdown-voice`, autonomous, 0 interventions,
5.55 minutes, 28 steps, $0.36, **$3.86 an hour**; `poc.mp4` 363.7 s, all checks
passed):

| | M1 (no words) | Rerun (words, refusals, memory) |
|---|---|---|
| Scenes reached | Town Center only | Town Center, Street 1, the Post Office |
| Room changes | 4 | 7 |
| Refused exits | 5 | 2 |
| Snack given | no | yes, to Shaggy, at step 18 |

Right after the first refusal it heard "Like, forget it! I'm not going over
there!" / "Not even for a Scooby Snack?" / "I think we have one left", and its
next action was the Scooby Snacks in the toolbar. The first time it gave the
snack to Velma ("Perhaps something else"); after the second refusal it gave it
to Shaggy, and the engine ran `Global.Snack_GivenA_`. On the street it followed
the gang's talk of the moaning, tried the Post Office, heard "It's definitely
quieter in here … We must be on the wrong track", and went back out.

**What it still gets wrong:** it didn't see that the snack had worked. The
click's outcome read "hit something; the scene stayed", and its scene memory
still said the road was refused, so it found the exit by exploring (the same
exit, clicked at its left edge) instead of retrying the road. Stage 4 fixed
this ([below](#stage-4-memory-that-goes-stale-stuck-checkpoints)).

### Stage 4: memory that goes stale, stuck, checkpoints

- **Memory that notices a change.** The engine logs `scene NAME starts` for
  every scene. When one plays for the first time in a run (characters reacting
  to something new: an item used, a first conversation), the runner says
  "something new happened (see what was said)" for that step, and in the
  per-scene memory everything tried before it is grouped under "Before step N,
  when something new happened (these may work differently now)". A scene that
  plays again (the same refusal) changes nothing.
- **Stuck.** Progress is anything new: a scene, a voice line, a room or a movie
  not seen before in this run. After `-StuckSteps` (8) steps with none, the
  model is told how long it has been and given the profile's `StuckHint`
  (*Showdown*: how to ask Scrappy for a hint, as the manual describes it).
  After twice that, its effort goes from low to medium. At `-StuckAbortSteps`
  (40) the run stops, naming the last checkpoint, rather than spend more.
  Every change of level is a `stuck` event in `run.jsonl`.
- **Checkpoints.** The engine writes the player's save in their slot as each
  game room starts and logs `player NAME saved in slot N`. On that line the
  runner copies the run's `saves\` folder to
  `checkpoints\NNN-<room>\` with a `checkpoint.json` (run, step, room, slot).
  `-ResumeFrom <checkpoint folder>` copies it into a new run and starts the
  engine with `--save-slot`; the game loads into that room. These are the
  game's own saves, made the way the game makes them; nothing is edited.
- **Diagnostics** (`-Diagnostics`) shows the model the engine's names for what
  each click hit and for the scenes that played. Every `run.jsonl` line and
  the report carry `"diagnostics": true`. Not used in any run so far.
- **Two fixes the runs turned up.** Step 1 now waits for the ready room's
  opening lines to end (input is held while they play; a resumed run's first
  click was lost to them), and the model hears those lines first. And a
  minimized game window is restored without taking the focus, with a
  `window_restored` event, instead of ending the run (it ended one resume test).

**The run** (`20261205-204024-showdown-stage4`, autonomous, 0 interventions,
5.02 minutes, 33 steps, $0.45, **$5.32 an hour**; `poc.mp4` 333.2 s, all checks
passed):

| | M1 | Rerun (words) | Stage 4 run |
|---|---|---|---|
| Left Town Center | never | step 22 | **step 16** |
| Game scenes reached | Town Center | Town Center, Street 1, Post Office | Town Center, Street 2, Front of the General Store |
| Refused exits | 5 | 2 | 2 |
| Checkpoints kept | — | — | 5 |
| Cost an hour | $3.91 | $3.86 | $5.32 |

After its second refusal it heard Shaggy ask for a Scooby Snack, fed him (step
15, "something new happened"), and its next objective read "now that Shaggy
has spoken and Fred urges moving, try leaving toward the town street again":
the road, which worked. Earlier, at step 13, after a new line from the
population sign, its objective was "try the road again now that something new
happened". On Street 2 it went nine steps without anything new; the stuck
notice came at step 30, and two steps later it left by an exit it hadn't tried.

The cost per hour went up because steps came faster (395 an hour against
about 300) and each context is longer (the marked memory and the eight-step
history repeat some lines); input stayed under 1,000 uncached tokens a step.

**Resume:** `20261205-204847-showdown-resume` started from the run's
`018-P10_Front_Of_General_Store` checkpoint, loaded straight into that room,
heard Shaggy and Velma's opening lines ("I like it here. The moaning's
quieter." / "That means we're on the wrong track."), and both of its clicks
registered.

Recovery from a crash inside a run came with segmented recording
([Stage 6](#stage-6-recording-at-length-crash-recovery-the-edited-copy)).

### Stage 6: recording at length, crash recovery, the edited copy

- **Segments.** Each recording (a master video and a master audio file) is a
  segment in `recording\seg-NNN\`. A new one starts every `-SegmentMinutes`
  (30 by default) and after a restart. On a planned rotation the next segment
  starts two seconds before the last one stops, so nothing is missed; a crash
  costs at most the segment under way.
- **Crash recovery.** If the game stops (the process exits, the window goes),
  the step that noticed it is logged as "the game stopped", the segment is
  closed, and the engine starts again from the last checkpoint as a new session
  with its own log (`engine-2.log`, …), up to `-MaxRestarts` (3). The model is
  told: "The game stopped at step N and was started again from its save at the
  start of ROOM (step M). Anything done after that is undone." What it had
  tried before is marked as possibly changed, as after a new scene. The restart
  is the agent's own; the run stays autonomous, and the report counts sessions
  and restarts.
- **Joining.** `Join-RunRecording.ps1` finds the segments in `run.jsonl`, muxes
  each into its own `segment.mp4` (kept), and joins them into `gameplay.mp4`.
  Where two segments overlap, the earlier one is cut where the next begins, by
  wall clock; across a crash the two simply follow each other (the gap is in
  the run log). `gameplay.json` holds each segment's wall-clock span and its
  place in the file. It can be run again on a finished run; the masters are
  never changed.
- **The edited copy.** `New-EditedCopy.ps1` makes `gameplay-edited.mp4`. It
  shortens only the time the game sat waiting for the model: from a step's
  result to the next decision, keeping 0.75 s at each end, and never while a
  voice line, a scene or a movie plays (from the engine logs, widened a second
  each side). It checks that no action falls in a cut and refuses otherwise,
  and lists every cut in `edited.json`. `gameplay.mp4` is the full record.
- **API retries.** Overload, rate limits, server errors and dropped
  connections are retried up to six times with a growing wait (`api_retry`
  events), so a long run doesn't end on one bad response.
- **A fix:** `Join-TgRecording` had written its cut times as text (`$S` and
  `$s` are the same variable in PowerShell), which the joiner tripped over.
  Earlier reports' `Cut` values are strings for that reason; the files were
  right.

**Tests** (both autonomous, with a test fault: a separate script killed
`scummvm.exe` once step N had its result):

| | `20261205-213822-showdown-crashtest` | `20261205-214649-showdown-crashtest` |
|---|---|---|
| Segments | 1 minute each: 5 (3 rotations, 1 restart) | 1 minute each: 3 |
| Killed after | step 9, while it was in Town Center | step 7 |
| Recovery | step 10 found it ("frame capture failed"), restarted from `005-P01_Town_Center`, played on to step 15 | the same, from `004-P01_Town_Center`, at the time cap |
| `gameplay.mp4` | 249.4 s; seams cut at the overlaps; the 6.4 s crash gap left out | 186.7 s, all checks passed |
| Edited copy | 6 cuts, 13.8 s shorter | 2 cuts, 8.4 s shorter |

The first test's video was rebuilt with `Join-RunRecording.ps1` after the
`Cut` fix; the second ran the whole path inside the runner. After the restart
the model heard the room's opening lines again, got the restart note, and at
step 12 retried the road "now that the sign has been clicked".

On the Stage 4 run (`20261205-204024-showdown-stage4`) the edited copy takes
21 s out of 333 s (13 cuts). Pauses are short at low effort (about 3 s a step,
the frame capture included), and in the first three minutes the characters
talk through most of them, so they stay.

### M2 run

Run `20261206-085012-showdown-m2`, 2026-12-06, on the pinned engine
([pre-flight](pre-flight-WP-146-m2-2026-12-06.md)). **Mode: autonomous**, 0
interventions, diagnostics off, Opus 5.5 at low effort (medium while stuck), a
new game from Sign In. **It did not reach the credits.** It stopped in the
Saloon after 36 minutes of play, on the stuck limit: nothing new for 40 steps.

| | |
|---|---|
| Play time | 35.97 min (08:50:40 to 09:26:38) |
| Steps, actions | 257, 257 (428.7 an hour) |
| Cost | $4.16, **$6.94 an hour** (cache reads priced as input, an upper bound) |
| Rooms reached | 13: Sign In, Difficulty, Town Center, the suspect board, Street 1–3, the Railroad Station, the Bank, the Post Office, the front of the General Store, the Saloon, Artie |
| Room changes | 64 |
| New scenes, lines heard | 37, 80 |
| Recoveries | 0 restarts (1 session), 0 API retries, 0 window restores |
| Checkpoints | 34, the last at the start of the Saloon (step 232) |
| Recording | 2 segments (one rotation at step 214), `gameplay.mp4` 2,191.9 s, all checks passed |
| Edited copy | 123 cuts, 246.5 s shorter: 1,945.6 s, video and audio within 0.07 s |
| Stop reason | `stuck: nothing new for 40 steps` at step 258 |

**How far it got, by step and minute:** Town Center at step 5 (1.7 min), the
suspect board at 18, Street 2 at 62 (9.9 min), the Railroad Station at 64,
Street 3 at 90, the Bank at 92, Street 1 at 101, the Post Office at 103, the
General Store's front at 119 (16.6 min), the Saloon at 167 (22.8 min), Artie's
close-up at 217. It picked up the Pop sign in Town Center. Of its 257 actions, 117 hit something, 39 hit
nothing, 26 landed where the game wasn't taking clicks, 20 were refused exits,
and 17 started something new.

**Where it stopped and why.** In the Saloon Artie is chained up, and the gang
is told the three keys are "somewhere in this room". The keys are hidden
hotspots: nothing on screen marks them (in the room's placement they are
clickables at depth −1, `OBJ_SALOON_KEY_HOTSPOT3`…`8`). The mechanical bull
wants a nickel. Every way out of the Saloon is refused until Artie is free, the
road back to Street 3 included (`P12_TO_P11` ×4, `P12_TO_P05` ×4,
`P12_TO_P17` ×3). The agent found one key-like spot by chance at step 217
("Jinkies! It's one of the keys!"), went back to the doors, the curtain, the
balcony, the piano, the chandelier and the characters, tried the bull five
times, and asked Scrappy about the exits, not the room. The last new thing was
at step 218; at step 258 the stuck limit ended the run. This is the risk the
pre-flight named: **hidden hotspots are invisible to a player that only looks.**

**What M2 showed about the agent:**

- The stuck counter counts steps with nothing new, and a new line or a room
  re-entered resets it. Before the Saloon it reached 8 seven times and 16
  twice and was reset each time; it worked as meant, but a resetting novelty
  isn't always progress.
- Scrappy's hints were aimed at exits and at characters it hadn't met as
  suspects, which say little. He is the game's own answer to hidden things.
- The toolbar's van and Scrappy at the bottom left often fell on "no click":
  most likely while a line was playing, when the game holds input.
- Nothing failed in the plumbing: one session, no crash, no retry, a rotation
  without a gap, checkpoints at every room.

**A fix found by the run:** the in-run edited copy failed; ffmpeg's expression
parser can't take one `select` of about 120 ranges ("Cannot allocate memory").
`New-EditedCopy.ps1` now cuts the kept ranges in chunks of 30, each from its
own window of `gameplay.mp4`, and joins the chunks. The copy above was made
after the run with it (7.9 minutes on the i9); `report.json`'s `edited_copy`
records that.

**What would take it further** (not built): when a room refuses every exit and
nothing new comes for a while, sweep the room in a grid (by hover, if the cursor
changes over a hidden hotspot as it does over the others: still to check) and send the
model what changed; and point Scrappy at the room's objects. Either is a
change to the agent, not the engine, and a hover sweep reads the cursor from
the screen, as a player would. The sweep is now built: see [The pointer
sweep](#the-pointer-sweep).

### The pointer sweep

Built 2026-12-06 after M2 stopped in the Saloon
([pre-flight](pre-flight-WP-146-m2b-2026-12-06.md)).

**Why it works there.** The engine gives the Saloon's hotspots 3–8 no cursor
while Artie is gagged, and the open hand once Velma has taken the gag off
(`saloon_rooms.cpp`). Three of the six hide a key. A key that is uncovered lies
on the floor, about 12 pixels across. A player finds them by moving the mouse
around and watching for the hand.

**What it does** (`Find-TgCursorSpots`, `New-TgSweepOverlay`):

- **When:** a scene has gone `-StuckSteps` (8) steps with nothing new, and the
  agent has been in it for three steps. It runs again in that scene only after
  something new has played there, or after a restart.
- **How:** the pointer is moved over the scene in a 16-pixel grid, with posted
  mouse moves and no clicks: 1,200 points in about 76 s (115 s in M2b; see
  [M2b run](#m2b-run) for the change). The engine's input
  log line `hover …, cursor NAME`, written when the pointer comes onto
  something new, gives the cursor at each point. A posted move is followed by
  SDL's leave, so the first hover line after a move belongs to that point; no
  line means the point shows what showed before.
- **What the model gets:**
  - each spot where the cursor isn't the plain arrow, in words (an open hand,
    an exit arrow and its direction, Scrappy wiggling), a point on it and its
    extent
  - whether a click has landed on the spot since the sweep
  - a second image: the screenshot with the sweep painted on (yellow for the
    open hand, blue for exits)
- **What it does not get:** object names; those stay in the sweep's file
  (`sweeps\step-NNN.json`). Diagnostics stay off.
- **One use of engine detail.** Neighbouring points join into one spot only
  when the log has the pointer on the same thing. Without that, the floor key
  beside Shaggy merged into Shaggy's spot, and the agent clicked Shaggy. A
  player tells the two apart by seeing the key; the model at 640×480 didn't.
- **When it doesn't sweep:** if the first row shows a held cursor (Scrappy, an
  item), the sweep stops after about 4 s and tries again a step later. If the
  game answers nothing, it tries again four steps later.

The sweep happens between a result and the next decision, so the edited copy
cuts it with the thinking pauses.

**Tests on M2's Saloon checkpoint** (`232-P12_Saloon`; autonomous, resumed):

| Run | Steps | Cost | What happened |
|---|---|---|---|
| `20261206-183536-showdown-saloon-sweep` | 28 | $0.42 | A frame capture timed out on a still scene (gfxcapture sends a frame only on a change). Fixed: the capture retries after a pointer nudge. |
| `20261206-184322-showdown-saloon-sweep2` | 38 | stopped | The sweep ran with Scrappy held, so the cursor was Scrappy everywhere. Fixed: the held-cursor check. |
| `20261206-185213-showdown-saloon-sweep3` | 60 | $1.10 | The sweep found the hotspots, and the agent clicked five of the six. The keys had been uncovered before the save; the floor key was merged into Shaggy's spot. |
| `20261206-190922-showdown-saloon-sweep4` | 60 | $1.22 | Spots split by object. Step 37: the floor key at 200,280 (a chain off). Step 53: the second key at 24,248. Artie free, the thanks, then the Hotel Hall at step 58. |

**Two fixes found on the way:**

- The engine log is now read from where the last read stopped, not whole each
  time. The sweep reads it every 15 ms.
- A frame capture on a scene with nothing moving no longer ends the run.

**The pointer on screen.** The agent never moves the Windows pointer. Each
posted message puts the game's cursor at its target for a moment, then SDL's
leave parks it at the window's edge. Clicks don't show a pointer travelling,
in play or in the recording, and a sweep looks like a still screen.

**Click marks in the video** (`Add-ClickMarks.ps1`, Jeff's call 2026-12-06):

- **What:** a copy of the edited video, `gameplay-edited-marked.mp4`, with a
  pointer and a ring drawn in. The pointer glides to each click's target in
  the half second before the click and rests there; a yellow ring shows where
  the click lands. Drags glide from start to end; waits and keys leave it.
- **From what:** the times and targets come from `run.jsonl`'s action events,
  mapped through `gameplay.json` and `edited.json`. The pointer and ring are
  drawn by the script, not taken from the game.
- **When:** `Join-RunRecording.ps1` makes it after the edited copy (`-NoClickMarks`
  to skip). `gameplay.mp4` and the edited copy stay as they are; audio is copied unchanged.
- **Checked:** on the Saloon test, at the floor key's click (step 37), the
  pointer is mid-glide 0.3 s before it and on the key with the ring 0.1 s
  after.

### M2b run

Run `20261206-192625-showdown-m2b`, 2026-12-06, on the pinned engine with the
pointer sweep ([pre-flight](pre-flight-WP-146-m2b-2026-12-06.md)). **Mode:
autonomous**, 0 interventions, diagnostics off, Opus 5.5 at low effort (medium
while stuck), a new game from Sign In. **It did not reach the credits.** It got
past the Saloon, where M2 stopped, then circled the town for 50 minutes without
moving the story on. Jeff had it stopped by hand after 128 minutes.

| | |
|---|---|
| Play time | 128.2 min (19:26 to 21:34) |
| Steps, actions | 522, 522 (244 an hour) |
| Cost | $10.41, **$4.87 an hour** (cache reads priced as input, an upper bound) |
| Rooms reached | 18: Sign In, Difficulty, Town Center, the suspect board, Street 1–3, the Saloon, Artie, the Bank, the Sheriff, a close-up (`Big_Head`), the Post Office, the General Store's front, the Railroad Station, Gummy, the Hotel Hall, Pie-Noon |
| Room changes | 113 by the agent's clicks |
| New scenes, lines heard | 64, 171 |
| Sweeps | 24 (2 stopped on a held cursor), 42.7 min in all, about 116 s each |
| Recoveries | 0 restarts (1 session) |
| Recording | 5 segments (rotations at steps 153, 263, 385, 502), `gameplay.mp4` 7,692.8 s, audio mean −20 dB |
| Edited copy | 347 cuts, 2,802.5 s shorter: 4,891.6 s (81.5 min), video and audio within 0.03 s |
| Marked copy | `gameplay-edited-marked.mp4`, 513 clicks, the same 4,891.6 s |
| Stop reason | stopped by hand at step 522; no `report.json` (the process was ended, so the run's own close-out didn't run; the figures here are from `run.jsonl`) |

**How far it got:** Town Center at step 5, Street 3 at 54, the Saloon at 57
(about 12 min). Sweeps in the Saloon at steps 126 and 136; Artie free and the
gang out of the Saloon by step 139 (28 min), where M2 had stopped at 36 min
with no key. Then the Bank, Street 1, the Sheriff, the Post Office, Street 2,
the General Store's front and the Railroad Station by step 186, Gummy at 187,
the Hotel Hall at 328 (76 min) and Pie-Noon at 341 (80 min).

**Where it stalled.** After Pie-Noon nothing it did moved the story on. From
step 341 to 522 it went round Town Center, Streets 1–3, the Railroad Station,
Gummy (eight visits in all), the General Store, the Saloon, the Hotel Hall and
the Bank, clicking spots it hadn't tried and asking Scrappy. The last new scene
played at step 471.

**What M2b showed:**

- **The sweep does what it was built for.** It found the Saloon's hidden
  hotspots in play, not only on the test checkpoint, and the agent freed Artie
  in 28 minutes.
- **The stuck limit never fired.** The longest spell with nothing new was 16
  steps: a new line (171 in all, the last at step 519) reset the count every
  time. While circling, the agent kept hearing new lines from people and from
  Scrappy, so it never counted as stuck. The limit can't tell a new line from
  progress.
- **Sweeps cost a third of the time.** 24 sweeps took 43 of the 128 minutes.
  Most were repeats of rooms already swept, run again because something new had
  happened *somewhere*: Town Center four times, Street 2, the General Store and
  the Railroad Station three times each.
- **The hold-up is knowing where to go, not seeing what's there.** A player who
  knows the game finishes it in about 45 minutes. The agent spent 128 minutes
  and 522 actions and was still in the middle.

**Fixes from the run:**

- **Faster sweep.** Timed on the Saloon checkpoint: the engine answers a move
  in 30 ms typically and 61 ms at the 99th percentile (358 points that
  answered; one outlier at 181 ms). Seven in ten points are plain background
  and give no line, so they wait out the timeout. A point now moves on as soon
  as both its lines are in, and the timeout is 70 ms, down from 90. Result:
  76 s for the full grid, with the same 25 spots, all six Saloon hotspots and
  the floor key among them.
- **No repeat sweeps of unchanged rooms.** A room is swept again only after a
  new scene has played in that room, or after a restart (which also clears the
  old sweeps, since the game went back).
- **A clean way to stop.** A file named `stop-run` in the run folder ends the
  run between steps, with `report.json` and the joined, edited and marked
  videos, as a cap would. M2b had to be ended by killing its process. Its
  audio was finished cleanly through the recorder's stop file, but the
  last video segment was cut off. That segment was remuxed with its timestamps
  kept (`master-video.cut-off.mkv` is the original) before
  `Join-RunRecording.ps1` was run by hand.

### Recording a person's play

`Record-Play.ps1` (Jeff's call after M2b, 2026-12-07) records a person playing
*Showdown*, for the clean copy of exit criterion 7. No agent or model takes
part. Run mode `human` is new; every line of `run.jsonl` and `report.json`
carries it, and `report.json` says who played (`-Player`).

- **The same pipeline as the agent's runs.** The engine is started by
  `Start-TgGame` (the pinned engine, a config and saves folder of the
  recording's own, the debug log). Recording is `Start-TgRecording`: the
  window's video and the game process's audio. `Join-RunRecording.ps1` joins
  them into `gameplay.mp4` when the window closes. There is no edited copy (no
  thinking pauses to cut) and there are no click marks. The game draws its own
  cursor under the real mouse, so the pointer is in the picture.
- **Chapters from the engine log.** Each `room ROOM_x: opening` line starts a
  chapter named after the room (`ROOM_P12_Saloon` gives "Saloon",
  `ROOM_P04_Street2` gives "Street 2"), and the credits line starts "Credits".
  The log's time is to the second, mapped into the video through
  `gameplay.json`. A room left again within 10 s (YouTube's shortest chapter)
  was passed through: the chapter before it runs on over it, and two chapters
  in a row in the same room become one. The first chapter starts at 0:00.
- **Three outputs:** `chapters.txt` (`m:ss Title` lines for a YouTube
  description), `chapters.json` (exact starts and rooms) and chapter markers
  in `gameplay.mp4`, written by stream copy. To rename a chapter, edit
  `chapters.txt` and run `-ChaptersFor <folder>`.
- **Window size (`-WindowScale`, default 2).** The game is 640×480. Left to
  itself, the engine's OpenGL manager opens the window at half the desktop's
  width, 4:3: 960×720 (1.5×) on a 1920-wide screen. That is the size of every
  agent recording so far. At 1.5× each game pixel is one or two screen pixels
  wide, alternating, so fine detail and text come out uneven. Record-Play
  writes `last_window_width`/`last_window_height` into the recording's config
  so the window opens at 2×, 1280×960, where each game pixel is an even 2×2
  block. 1 and 1.5 are the other choices. Resizing during a recording isn't
  supported: the video can't change size partway.
- **Stopping and going on.** One recording runs from launch to the window
  closing. `-ContinueFrom <folder>` starts a new recording with the earlier
  one's saves.
- **Where:** `C:\pcloud\scooby-engine\play-recordings\<time>-showdown-play\`.
  Nothing is uploaded.

**Checked:**

- **Chapters on M2b's recording** (a copy): 81 chapters over 128 minutes,
  written into the MP4 and read back by ffprobe; the video and audio are
  unchanged. They agree with the run log: the Saloon at 12:17 and Artie at
  26:13.
- **A short live session** (2026-12-07): posted clicks stood in for a player
  through Sign In and Difficulty, then the window was closed. Result: an
  82.1 s `gameplay.mp4` at 960×720 with the game's audio (mean −21.7 dB). It
  has three chapters (Title Screen 0:00, Sign In 0:22, Difficulty 0:43), each
  within a second of the picture changing. `report.json` and every
  `run.jsonl` line say `human`. Town Center opened the second the window
  closed, so it is past the video's end and gets no chapter.
- **At 2×** (the same session, 2026-12-07): the engine log has
  `Setting 1280 x 960`, `gameplay.mp4` is 1280×960, and the posted clicks,
  scaled to the window, landed (the name on the Sign In board).
- **Not yet checked:** a whole play, and the game's cursor in the picture
  under a real mouse (the test's moves were posted).

### A/V sync

**Measured with a controlled source on the engine's own audio path.**
`Test-AvSync.ps1` runs `av-sync-source.exe`, an SDL2 window that once a second
turns white and starts a 1 kHz tone in the same frame through SDL2 audio,
opened the way the engine opens it (44.1 kHz, a 1,024-sample buffer, WASAPI),
and logs that moment. The agent's own recorder records it, the MP4 is muxed the
same way, and the script finds each white edge and tone onset in the MP4.

Run `20261205-174241-avsync-test`, 12 flashes, all paired:

| | Mean | Range |
|---|---|---|
| Sound after picture in the MP4 | **47 ms** | 35–74 ms |
| Picture after the flash | 37 ms | 8–42 ms (about one frame at 30 fps) |
| Sound after the flash | 84 ms | 75–96 ms |

The sound's lag is mostly SDL's and WASAPI's own output buffering: the helper
places each audio packet at the audio engine's own timestamp, so the recording
has the sound where the engine's mixer had it, as the live game does. 47 ms
of sound after picture is well under what viewers notice.

**Drift over five minutes** (run `20261205-174323-avsync-test`, 300 flashes,
all paired): sound after picture averaged 51 ms, and the sound's lag behind
the flash held at 79–80 ms minute by minute. A straight-line fit gives
0.5 ms a minute for the sound's lag and 0.9 ms a minute for sound after
picture. That is inside the noise of a five-minute test, but if it is real it
would add 130–220 ms over a four-hour run.
Segmented recording (Stage 6) bounds it, since each segment's pair is anchored
afresh; a 20-minute segment would carry under 20 ms. The video had one hiccup:
8 of the 300 flashes, all in the first 70 s, reached the file 65–239 ms late,
so the capture can stall briefly under load; the next frames were on time.

Two things learned on the way:

- A first test source that played its tone through .NET's `SoundPlayer` (the
  old waveOut path) put the tone 170 ms late once warm and 495 ms late on the
  first play. That is the player API's latency, not the recorder's, so the test
  uses SDL like the engine.
- **Click sounds in the game can't stand in for the test:** Sign In's music
  plays under the click, and the click's onset was found in only some of the
  windows checked. The pressed letter does show one frame (27–33 ms) after the
  posted click.

## Decisions

Jeff approved all five on 2026-12-05 ([decision log](../ai/DECISIONS.md)):

1. **Architecture C** as built: an outside PowerShell program, posted input,
   the debug log for verification only, hidden state only in diagnostics mode.
2. **Model:** Opus 5.5 at effort `low` by default. The credential lives on the
   machine (`ant auth login`, or an `ANTHROPIC_API_KEY` User environment
   variable), never in git.
3. **Recording stack:** FFmpeg plus the self-built audio helper, not OBS.
4. **Where the agent lives:** `tools/agent/` in this repo.
5. **Where runs go:** `C:\pcloud\scooby-engine\agent-runs\` (the default
   `-OutputRoot`), one folder per run.
