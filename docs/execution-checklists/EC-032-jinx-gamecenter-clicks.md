---
layout: default
title: "EC-032: WP-158 Jinx Game Center clicks run sheet"
---

# EC-032: WP-158 *Jinx*'s Game Center: clicks, exits and the idle timer — run sheet

**Paired WP:** [WP-158](../work-packets/WP-158-jinx-gamecenter-clicks.md)
**Purpose:** Run WP-158 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** done 2026-12-14.

Decisions D1 and D2 are the WP's, not this sheet's. Where a step depends on
one, it names it.

---

## Pre-flight

- [x] WP-158 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1 and D2 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-158](../reference/pre-flight-WP-158-2026-12-14.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA`,
    `HD.MMA` and `HD.MMP`;
  - the room's states and each click's handler;
  - the exit choice and the Scooby Snack rule;
  - the avatar's answer and the clickables;
  - the ushabti's statement, sequence and startup sequence;
  - ops 7, 10, 13 and 14;
  - the idle timer and the tags it reads;
  - where the items sit in the save;
  - two damaged copies, byte by byte, both past byte 5,000;
  - the lines that change.
- [x] At least 1 GB free on C:.
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip holds WP-157's merge, and the game files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 1:15)

- [x] WP-158 §Scope 1 in `mmfw-scripts.md`, each with its address: the
      states, the clicks, the exits, the avatar's answer, the clickables
      and tag 7, ops 7, 10, 13 and 14, `Dialog`, `CharacterWithSound`,
      `SequenceIDs`, the idle timer. Hex from *Jinx*.
- [x] The details the pre-flight leaves to Step 1, settled or named.
- [x] `Get-MmfwScript.ps1` checks §Scope 2, with 0 faults on all three
      titles.
- [x] `-Idle <seed>,<ticks>` prints the Game Center's picks.
- [x] The probe shown to fail on both damaged copies.

**Outcome:** done 2026-12-14. Docs worktree
`wp-158-jinx-gamecenter-clicks-exec` from `main` `58c61b9`; fork worktree
`wp-158-jinx-gamecenter-clicks` from #142's merge `7829015a3d`. The six
game files' SHA-256 equal the pre-flight's. The format page gains the
room's tags 5, 7, 8, 10, 11, 12/14/16, 15/17, 18 and 22, ops 7, 8, 10, 13
and 14, and four sections: the states and the clicks, the exits, an
avatar's answer (`0x42FBF0`) and the idle timer (`0x42FF30`). Of the four
details left to Step 1, three are settled there: a clickable plays label
*n* + 2 (`0x431CF0`), so 2, 3, 4 in turn; an even draw is a line, an odd
one a fidget; the first tick is 5,000 ms after the arrival's sequence ends.
What calls slot 12 (`0x43FE80`) is an Unknown. The probe: 0 faults over
*Jinx* (977 of 977 rooms, 19 of 19 clicks), Activity Challenge (117 of
117, 1 of 1) and *Case File #1* (Gen 3), with seven exits without
sequences and room 837's missing ID noted; bad-hide and bad-dialog each
fail naming the object, exit 1. `-Idle 147,15`: 15 ticks, exit 0. Docs
[#444](https://github.com/barefootbetters/terraglyph-engine/pull/444)
opened.

## Step 2 — The states, the clicks and the ops (time-box: 2:00)

- [x] The normal, sequence and leave states; a click during a sequence
      does nothing.
- [x] The exits, the gang, the clickables, and the still pictures and
      animations, each through the logic pool first.
- [x] Ops 7, 13 and 14; op 10 and op 7's toolbar logged by name and
      skipped; an item op 7 pairs warns.
- [x] The exits: the Scooby Snack rule, the exit sequence, then D1.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** done 2026-12-14. `mmfw_room.{h,cpp}` keeps the normal,
sequence and leave states; a click during a sequence logs `nothing, a
sequence is playing`. The gang, the clickables, the still picture and
animation and the exits each go through the logic pool first. Ops 7, 13
and 14 run in `mmfw_sequence`; op 10 and op 7's toolbar are logged by name
and skipped. The exits: the Scooby Snack rule by slot 25, else the exit
set's sequence chosen as the entrances are, then the leave and D1 (the
room closed with its mark, the player saved, a warning naming the scene,
the menu signed in). Two fixes to WP-157's room were needed on the way:
the avatars' animation keys 0, 1 and 2 (traced at `0x4414C0`, `0x441820`,
`0x42F810`), without which a fidget ran on into the talking loop; and the
placed animations and clickables started at their first label, without
which they weren't drawn or clickable. A click lands on a sprite's opaque
pixels. TerraGlyph-only build: exit 0, no warning or error lines.

## Step 3 — The idle timer and the checks (time-box: 2:00)

- [x] The idle timer as `0x42FF30` runs it (D2).
- [x] At `resource` level 3, the lines for the newly checked types equal
      the probe's.
- [x] The scripted pass at `graphics` level 3, as WP-158 §Scope 8 lists.
      Its idle picks equal `-Idle`'s from the same seed. Shown to fail with
      the exit's first-time check reversed.
- [x] The two damaged copies: each warns naming the object, and the room
      carries on without crashing.
- [x] WP-157's lines unchanged, but for the pre-flight's four.
- [x] Jeff at a normal launch (WP criterion 6), told the exact steps.
- [x] The direct-file-API grep finds nothing.

**Outcome:** done 2026-12-14. The idle timer runs as `0x42FF30` does. 19
`clicks` lines equal `clicks.csv`, and 977 `room` lines `rooms.csv`, 0
differ. The pass logs `game center clicks: closed, 23 clicks, 0 failed`;
its ten idle ticks from seed 147 equal `-Idle 147,10` line for line; with
the exit's first-time check reversed it fails 2. bad-hide fails the room
line and the ushabti's 2 checks, bad-dialog the `Dialog` line and Fred's
answer; each reaches `self-test done` with no player left. WP-157's lines:
71 change, not F11's four (WP-158 §Result). Jeff at two launches: the
gang, the beetle and tree, the ushabti, the pyramid exit's Scooby Snack
line, the idle fidgets and timeout sequence, and the town exit's leave
then D1. The first launch's town exit played the "again" sequence with
flag 7 already set; a watch on flag 7 didn't reproduce it, and the second
launch played the first-time 65. The direct-file-API grep finds nothing.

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
- [x] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** done 2026-12-14 but this PR's merge. Local gate against
WP-157's run (`7829015`): Showdown 94 s and Phantom 99 s, 0 changed, 0
added; *Jinx* 30 s, 71 changed and 1,883 added, each named in #143. Docs
[#444](https://github.com/barefootbetters/terraglyph-engine/pull/444)
merged (`31b5ada`). Fork
[#143](https://github.com/barefootbetters/scummvm/pull/143), opened
against `classics` by mistake and moved to `scooby-engine`: its first push
run (49349999905) failed on the 71 and on one Phantom line, a narrator line
that found 4 streams playing in the baseline. The accept run (49366627120),
started from this session at Jeff's word after his own didn't reach
GitHub, passed with Showdown and Phantom at 0 changed and *Jinx* at 71, and
recorded them; the push run's second attempt passed (Showdown 202,509
lines, Phantom 200,183, *Jinx* 49,859). Jeff merged it (`219798bbcc`).
This closing PR is the last box.

## Definition of done

- Every step's outcome is recorded above.
- WP-158's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-158 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The films: their format and decoder, so the arrivals and the exits play
  whole (WP-157 D1).
- The toolbar and inventory: op 7's toolbar and op 10, the items' pairs,
  tag 12's lines.
- Phantom's `4 streams playing` lines still vary from run to run; the
  self-test could normalize them, as fork #110 did for the hint check.
- Flag 7 set before the first town exit at Jeff's first launch: watch for
  it in the next packet that touches the exit.
- Tag 18 and the stage's chance for tag 7, both Unknown; Scooby's queued
  label (`+0x40`); what calls slot 12.
- `Get-MmfwScript.ps1`'s comment help still doesn't parse with `Get-Help`.
