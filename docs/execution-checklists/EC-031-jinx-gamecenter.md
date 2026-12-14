---
layout: default
title: "EC-031: WP-157 Jinx Game Center run sheet"
---

# EC-031: WP-157 *Jinx*'s Game Center and the room engine — run sheet

**Paired WP:** [WP-157](../work-packets/WP-157-jinx-gamecenter.md)
**Purpose:** Run WP-157 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** done 2026-12-14.

Decisions D1 and D2 are the WP's, not this sheet's. Where a step depends on
one, it names it.

---

## Pre-flight

- [x] WP-157 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1 and D2 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-157](../reference/pre-flight-WP-157-2026-12-13.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA` and
    the four `.MMF` films;
  - every `CommonInteractionScene` tag's handler;
  - every `Sequence` op's fields, and the ones in scope;
  - the entrance choice and the silent sequences;
  - `Avatar`, `AvatarInstance`, `LipsPicture` and `Dialog`, and the
    lip-sync table;
  - where the per-scene bytes and flags sit in the save;
  - two damaged copies, byte by byte, both past byte 5,000;
  - the lines that change.
- [x] At least 1 GB free on C:.
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip holds WP-156's merge, and the game files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 1:30)

- [x] The types in WP-157 §Scope 1 in `mmfw-scripts.md`, each field with
      its address: every room tag, every sequence op, the arrival and the
      lip-sync. Hex from *Jinx*, Activity Challenge and *Case File #1*.
- [x] `Get-MmfwScript.ps1` shows the new types with `-Name`, and checks
      them: references land and name the right type, every op known with
      a value of the right kind, every avatar ID a room plays is placed in
      it, every sequence set's sequences land. 0 faults on all three
      titles.
- [x] The probe computes an avatar's mouths over a sound.
- [x] The probe shown to fail on both damaged copies.

**Outcome:** done 2026-12-13. Docs worktree `wp-157-jinx-gamecenter-exec`
from `main` `ec0e7e7`; fork worktree `wp-157-jinx-gamecenter` from #141's
merge `112987aba5`. The game files' SHA-256 equal the pre-flight's. The
format page gains *The rooms*: `GameCenterScene`, `CommonInteractionScene`'s
24 tags with their handlers (tag 7 still Unknown), the arrival, the
sequence player's ops, the gang's types and `LogicStatement`'s 15
conditions; `mmfw-sounds.md` gains which mouth a lip-sync byte picks. The
probe checks the 17 room types: *Jinx* 977 of 977, Activity Challenge 117
of 117, 0 faults. *Case File #1* uses the same names with Gen 3 layouts, so
its objects are listed as Gen 3, not checked, and give no hex. `-Mouths
fredAAvatar -Line 0x000001C0` prints 39 ticks, exit 0. bad-speaker fails
naming step 15's avatar 9, bad-gang naming record 3's object 359, a
`Picture`; exit 1 for each. The pizzeria's sequence 107 is noted, not
failed, and the talking label isn't required: deviations from WP-157
§Scope 2. `-Mouths` was missed at first and added before #441 merged.

## Step 2 — The sequence player and the avatars (time-box: 2:30)

- [x] `mmfw_sequence`: the ops in scope as `0x440490` runs them; the others
      logged by name and skipped. The silent mode.
- [x] Avatars: standing, saying a sound with lip-sync, playing an
      animation.
- [x] Films per D1.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** done 2026-12-13. `mmfw_sequence.{h,cpp}` holds the logic
conditions and the player: ops 0–5, 15, 16 and 29–34, the talk count and
the animation wait; silent mode skips ops 0, 2, 4, 5, 33 and 34; the clicks
packet's ops are logged by name and skipped. `mmfw_sound` reads a sound's
lip-sync bytes and length. An avatar stands at its rest label, says a line
from its talking label with a mouth each 80 ms tick, and goes back to rest
at the line's end (Inferred). Each film is warned of by name and skipped.
`make` exit 0, no error or warning lines.

## Step 3 — The Game Center (time-box: 2:30)

- [x] Scene 12 in `runGen2()`: the room from its record; the music; the
      gang; the still pictures and animations; the clickables and exits as
      regions. Tags out of scope read, checked and logged.
- [x] The arrival: the first arrival or the entrance, chosen as `0x437230`
      does; then the room per D2.
- [x] The per-scene bytes and flags saved with the player and read back.
- [x] At `resource` level 3, the lines for the new types equal the probe's.
- [x] The scripted pass at `graphics` level 3, as WP-157 §Scope 8 lists.
      Shown to fail with the first-visit check reversed.
- [x] Each speaker's mouths over a line equal the probe's.
- [x] The two damaged copies: each warns naming the object, and the room
      still opens without crashing.
- [x] WP-152's to WP-155's lines unchanged; WP-156's change only as the
      pre-flight says.
- [x] `mms_info` shows the new types; `seq_play` runs a sequence. Run at
      Jeff's launch, since the console needs a window.
- [x] Jeff at a normal launch (WP criterion 7), told the exact steps: a
      new name, Play, a level.
- [x] The direct-file-API grep finds nothing.

**Outcome:** done 2026-12-14. 977 `room` lines equal the probe's
`rooms.csv`, 0 differ. The pass logs `game center: closed, 4 visits, 0
failed`: the first arrival (sequence 50, 6 films skipped, 2 lines, done at
18,470 ms) with its save read back; from Sign In no sequence; from scene 21
its first entrance (sequence 51), then `4 of 7` (sequence 61). All six
lines' mouths are "the same" as the rule's; Fred's and Shaggy's first lines
equal the probe's `-Mouths`. With the first-visit check reversed, `4 visits,
6 failed`; restored and rebuilt. bad-gang leaves the gang out with a
warning and the room opens; bad-speaker warns that avatar 9 isn't in the
room and the arrival ends; both reach `self-test done`. WP-152's to
WP-155's lines are unchanged; WP-156's change in five lines, not the
pre-flight's four (Step 4). Jeff's launch, 2026-12-14: the arrival, the
room staying, clicks on the exits and all five avatars logged, `seq_play`
with three lines and their mouths, `mms_info` run, the mark set and the
player saved on closing. The grep finds nothing. `console.h` declares
`seq_play` and isn't on the scope lock.

## Step 4 — The PRs (time-box: 0:45)

- [x] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named. *Jinx*'s run time recorded.
- [x] First docs PR: the format page and the probe.
- [x] Fork PR opened.
- [x] Its `terraglyph-selftest` check is green, with *Jinx* changing only
      the pre-flight's lines, accepted by Jeff with an accept run. The
      self-hosted runner must be online.
- [x] Jeff merged it.
- [ ] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** done 2026-12-14 but this PR's merge. Local gate against
WP-156's run (`112987a`): Showdown 93 s and Phantom 80 s, 0 changed, 0
added; *Jinx* 21 s, 5 changed and 2,115 added. The five: three `level
scene: to scene 12, not built: …` lines and one `sign in scene: to scene
12, not built: …`, now `to scene 12; scene 12, previous 3` and `previous
5`, and the Sign In line after it, now `previous 12`. Two stray films-index
CSVs in the runner's *Jinx* folder were deleted first. Docs
[#441](https://github.com/barefootbetters/terraglyph-engine/pull/441)
merged (`fb0db8e`). Fork
[#142](https://github.com/barefootbetters/scummvm/pull/142): Jeff's accept
run 49305062229 passed and recorded the change, then the push run
49247988739 passed on its second attempt (Showdown 202,509 lines, Phantom 200,183, *Jinx*
48,047). Jeff merged it (`7829015a3d`). This closing PR is the last box.

## Definition of done

- Every step's outcome is recorded above.
- WP-157's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-157 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The films: their format and decoder, so the first arrival plays whole
  (D1).
- The Game Center's clicks, logic and exits, so the room goes somewhere;
  then the Mystery Van toolbar and the inventory.
- `Get-MmfwScript.ps1`'s comment help still doesn't parse with `Get-Help`.
