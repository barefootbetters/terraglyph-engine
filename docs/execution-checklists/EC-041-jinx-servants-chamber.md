---
layout: default
title: "EC-041: WP-167 Jinx Servants Chamber run sheet"
---

# EC-041: WP-167 *Jinx*'s Servants Chamber — run sheet

**Paired WP:** [WP-167](../work-packets/WP-167-jinx-servants-chamber.md)
**Purpose:** Run WP-167 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** ✅ done 2026-12-20.

Decisions D1 to D3 are the WP's, not this sheet's. The time-boxes are the
executing session's own time, set from WP-163's.

---

## Pre-flight

- [x] WP-167 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork. The open PRs were #458
      (WP-162) and fork #157 (Android).
- [x] D1 to D3 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-167](../reference/pre-flight-WP-167-2026-12-19.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA`,
    `Mummy_01.MMF`, `HD.MMP` and `HD.MMA`;
  - scene 18's case, `GenericScene` and its vtables;
  - both rooms' records;
  - the map's statements and sequences;
  - ops 17, 18 and 19;
  - the Diary and Daphne;
  - two damaged copies, byte by byte;
  - the lines that change.
- [x] At least 1 GB free on C:: 77.6 GB.
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim, `wp-167-jinx-servants-chamber` off
      `5d7f10a5dc` and `0806cbe`. `C:\dev\scummvm` is untouched. The fork's
      tip holds WP-166 (`5d7f10a5dc`), and the game files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 0:15)

- [x] `docs/formats/mmfw-scripts.md`: §Scope 1, each fact with its
      address, and hex from *Jinx*.
- [x] The details the pre-flight leaves to Step 1, settled or named.
- [x] `Get-MmfwScript.ps1`: 0 faults over *Jinx*, Activity Challenge and
      *Case File #1*.
- [x] The probe shown to fail on both damaged copies.

**Outcome:** The format page has `GenericScene` (constructor, slots against
the Game Center's, scene 18's case), ops 17, 18 and 19 in the op table, the
idle timer's empty side, and a section *The Servants Chamber*: both rooms,
the map, the Diary and Daphne, the way in and out, with hex. The pre-flight's
four details:

- **An empty side of the idle timer** (`0x42FF30`): nothing, and no second
  draw (`0x43006B` and `0x43015E`, each `JLE 0x430247`); the counts still
  update. The engine already did this.
- **The normal state's slots 17 and 18** aren't its own: the vtable ends at
  slot 16, and what follows is the next class's RTTI locator and deleting
  destructor.
- **Fred's dialog of 0**: none (`0x42E980`), so a click on him fidgets.
- **The console arrival's scene before**: the command's argument, 16 by
  default.

Two found on the way: WP-167's map table has 229 and 231 swapped (225,
charcoal held, adds 231; 226 adds 229), and op 7 already makes 6 when 2 or
5 is given with the other held (WP-159).

The probe over the three titles: exit 0, 0 faults; `GenericScene` 28/28 in
*Jinx*, 1/1 in Activity Challenge, Gen 3 for *Case File #1*. Every earlier
CSV is byte for byte as the probe on `main` writes it; `generic.csv` is new.
On the damaged copies, exit 1: `bad-timeout` fails 791 (op 17 names 245,
which room 820's sets haven't), `bad-room` fails 821 (its room is 819, a
`SceneAndGameState`). The probe on `main` passes both.

## Step 2 — The engine (time-box: 0:20)

- [x] Scene 18: the room by flag 78, through a `GenericScene` room scene.
- [x] Ops 17, 18 and 19.
- [x] A snack's flag 5 in the Game Center only.
- [x] The exit to 16: its sequence, then the main menu (D2).
- [x] The two console commands (D1).
- [x] The `resource` lines for the 28 `GenericScene`s.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** `runGameCenterScene` became `runRoomScene`, which runs the Game
Center and any built `GenericScene`; scene 18 is the one built.
`findGenericRoom` reads flag 78 and the application's `0x2C` or `0x30`. The
room keeps its idle sequences as a list: tag 17 fills it, op 17 adds (and
warns if the room's sets haven't the ID), op 18 takes out (and warns if the
list hasn't it), op 19 empties. A snack sets flag 5 only in scene 12. An
exit to a scene not built leaves as the Game Center's do, naming the room.
`scene_go <scene> [<from>]` and `item_give <item>` are the console's new
commands. The build has 0 errors and 0 warnings in `engines/terraglyph/`.

## Step 3 — The checks (time-box: 0:20)

- [x] At `resource` level 3, the `GenericScene` lines equal the probe's.
- [x] The scripted pass, as WP-167 §Scope 8 lists. Shown to fail with op 17
      not adding to the list.
- [x] The two damaged copies: each warns naming the object, and nothing
      crashes.
- [x] Earlier lines unchanged, but for the pre-flight's F9.
- [x] Frames of both rooms, the map's film and the Diary's looked at, kept
      local.
- [x] The real loop driven once, from the console command through the map,
      the Diary, Daphne and the exit, before Jeff's launch.
- [x] Jeff at a normal launch (WP criterion 6), told the exact steps.
- [x] The direct-file-API grep finds nothing.

**Outcome:** The engine's 28 `generic scene` lines equal the probe's
`generic.csv`, row for row. The pass ends `closed, 16 clicks, 0 failed`;
built with op 17 adding nothing, `4 failed` (the list after 234, the idle
tick, the tick's sequence, the room again). It checks film 16 by its last
frame against `Get-MmfwFilm.ps1`'s, since `SCfirstEntry` ends on the
picture it starts on. On `bad-timeout` the engine's `room` line fails 791,
op 17 warns naming 791 and 245, and the pass's second visit fails; on
`bad-room` its `generic scene` line fails 821, the room isn't built with a
warning naming 821 and 819. Both reach `self-test done`. *Jinx* changes
none of its 58,189 baseline lines and adds 1,984.

The real loop, on a temporary build that clicked for itself (not
committed): `debugGoScene`, as `scene_go 18` calls it, from the Game
Center; entrance 222; the sky and the vase; the map, 224 and film 16; the
rubbing given as `item_give 6` does and held on the map, 234 and film 15;
the Diary, 237 and film 13; Daphne, 238; the exit, 243, then the main menu;
scene 18 again, 223, with the Diary gone. Each film ended in its length
with 0 ms waiting for its sound. A click on the face during entrance 222
did nothing, as a click during a sequence does. The frames were looked at
and kept local. The wall map stays in the picture after 234: it is painted
in the background, and picture 2 (`SCMPclickMap`) differs from it in 319
pixels, so hiding it takes away the click, not the map.

Jeff's launch, 2026-12-20, in his words: "yes it all looks and sounds
right". Its log holds `item_give 6` and `scene_go 18 from 16`, typed in the
Game Center; entrance 222; the rubbing held on the map the first time, 233,
with films 16 and 15 ending in their lengths and op 17 adding 235 and 236;
the exit, 244, and the main menu signed in. The rest of his steps aren't in
that log and rest on his words. WP criterion 6 is corrected: the map no
longer takes a click, rather than being gone.

`grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/` finds
nothing, and the fork diff stays in `engines/terraglyph/`.

## Step 4 — The PRs (time-box: 0:15, and about 7 minutes for each gate run)

- [x] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named.
- [x] First docs PR: the format page and the probe
      ([#472](https://github.com/barefootbetters/terraglyph-engine/pull/472)).
- [x] Fork PR opened
      ([barefootbetters/scummvm#168](https://github.com/barefootbetters/scummvm/pull/168)).
- [x] Its `terraglyph-selftest` check is green, with *Jinx* changing only
      the pre-flight's lines, accepted by Jeff with an accept run. The
      self-hosted runner must be online.
- [x] Jeff merged it.
- [ ] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** The local gate passed: Showdown 0 changed, 0 added; Phantom 0
changed, 1 added, `Backward seeking in GZipReadStream detected` from
ScummVM's common code; *Jinx* 0 changed, 1,984 added, ending with the
pass's closing line and `self-test done`. The push check on `7ed6245fe2`
passed (run 50580695821), and Jeff's accept run, 50635448946, passed on all
three titles. Jeff merged the fork PR as `5dfcf524b4` and #472 as
`37974ac`. The merge's gate run, 50637016981, passed against the accepted
run and saved `5dfcf524b4`'s baseline. Against `5d7f10a5dc`'s, Showdown and
Phantom are identical (the GZip line isn't in the CI's), and *Jinx* only
gains its 1,984 lines. The closing docs PR is this sheet's last box.

## Definition of done

- Every step's outcome is recorded above.
- WP-167's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-167 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The Pyramid Interior and Entrance, the way to this room.
- How the charcoal rubbing is made: traced after all, op 7 (WP-159). The
  Dig Site and the Pizzeria, which give its halves, aren't built.
- The other 27 `GenericScene` rooms, which the room scene now serves.
