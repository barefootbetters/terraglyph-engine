---
layout: default
title: "EC-043: WP-169 Jinx Pizzeria run sheet"
---

# EC-043: WP-169 *Jinx*'s Pizzeria — run sheet

**Paired WP:** [WP-169](../work-packets/WP-169-jinx-pizzeria.md)
**Purpose:** Run WP-169 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** ✅ done 2026-12-22.

Decision D1 is the WP's, not this sheet's. The time-boxes are the executing
session's own time, set from WP-168's.

---

## Pre-flight

- [x] WP-169 is 📝 Drafted on `main`, and nobody else holds it: no other
      PR, branch or worktree in this repo or the fork names it.
- [x] D1 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-169](../reference/pre-flight-WP-169-2026-12-20.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA`,
    `Mummy.MMF`, `HD.MMP` and `HD.MMA`;
  - every scene case's test, field and constructor;
  - the two rooms' records, exits, entrances and logic;
  - where snacks come from;
  - two damaged copies, byte by byte;
  - the line that changes.
- [x] At least 1 GB free on C:.
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim, off `3844cccfd7` or later and `main`.
      `C:\dev\scummvm` is untouched. The game files' hashes match the
      pre-flight's.

**Claimed 2026-12-20:** branch `wp-169-jinx-pizzeria` in both repos, off
`3844cccfd7` and `86507df`. All seven hashes match. 56 GB free on C:.

## Step 1 — The format and the probe (time-box: 0:15)

- [x] `docs/formats/mmfw-scripts.md`: §Scope 1, each fact with its
      address, and hex from *Jinx*.
- [x] The two corrections made where the page states the old fact.
- [x] The details the pre-flight leaves to Step 1, settled or named.
- [x] `Get-MmfwScript.ps1`: 0 faults over *Jinx*, Activity Challenge and
      *Case File #1*, and every earlier CSV unchanged.
- [x] The probe shown to fail on both damaged copies.

**Outcome:** Done. The format page has the rest of the scene table, the
player's items, the four rooms with a class of their own, where snacks come
from, and a section on the Pizzeria. The two old facts are corrected where
they stood. The details left to this step:

- **Slot 21 and the bottle game.** `0x454ED0` is the entry of its state
  `SequenceDone`, by the RTTI name of its vtable, `0x479A30`: slot 21 ← 1
  if it is 0. Scene 25's class is `ScenePizzeriaFountain`. Observed (code).
- **Flag 85.** `0x457E9D` is in `0x457E70`, the entry of the Redemption
  Game's state `BreakDown` (vtable `0x479D64`). `GetPrize` (`0x457CC0`)
  goes there once flags 80 to 83 are all set. So the sign goes up when
  every prize is won. Observed (code).
- **The Food Fight's snack.** `0x44D450` is called by `0x44D240`, and that
  by `0x44BA90`, in `PhysicsThread`'s vtable. It uses the scene fields that
  `SceneFoodFight`'s constructor (`0x44BC40`) writes.
- **An item the toolbar hasn't.** Op 7 adds any number, and a slot reads
  its picture past the list with no check, so what shows is undefined.
- **The bare strip by the sign.** The engine finds the exit to 26 on it. In
  the game that is Inferred, from the regions and layers.
- **`PZtableMask`.** The table draws in front of the gang with its napkin,
  menu and shakers in place (a frame of the real loop, kept local).

The probe is exit 0 with 0 faults on all three titles, and every CSV is byte
for byte as `main`'s probe writes it. Both damaged copies exit 1. `bad-item`
fails 992: op 7 names item 50. `bad-label` fails 987: op 2 sends avatar 4 to
label 222, which `Shaggy_A` doesn't have.

## Step 2 — The engine (time-box: 0:20)

- [x] Scene 24, `0x44` or `0x48` by items 0 and 1, through the room scene.
- [x] The two warnings: an unknown item, an unknown label.
- [x] The exits to 25 and 26: their sequences, then the main menu.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** Done in fork commit `ca648e09b8`. `findGenericRoom`'s table
gains two items a row, and `isGenericSceneBuilt` names 24. An unknown item
is neither given nor taken. An unknown label still ends the animation, as in
the game. `Check-ScummvmStyle.ps1` reports 0 source findings. Its one commit
finding is the `Co-Authored-By` trailer, as on every TerraGlyph commit.

## Step 3 — The checks (time-box: 0:20)

- [x] The scripted pass, as WP-169 §Scope 6 lists. Shown to fail with the
      room always built from `0x48`.
- [x] The two damaged copies: each warns naming the object, and nothing
      crashes.
- [x] Earlier lines unchanged, but for the pre-flight's F9.
- [x] Frames of both rooms, their first films, the napkin before and after,
      and the sign looked at, kept local.
- [x] The real loop driven once, from the Game Center through the Town, the
      napkin and back, then the Turnbuckles, before Jeff's launch.
- [x] Jeff at a normal launch (WP criterion 6), told the exact steps, the
      console command included.
- [x] The direct-file-API grep finds nothing.

**Outcome:** Done.

- **The pass** ends `pizzeria pass: closed, 17 clicks, 0 failed`. It
  follows §Scope 6. Run twice, it logs the same lines.
- **With the room always built from `0x48`**, the pass logs `18 failed`.
- **The damaged copies.** On `bad-item`, op 7 warns naming
  `thePizzeriaSequencePickUpNapkin`, nothing is given, and the pass fails 2
  checks. On `bad-label`, op 2 warns naming
  `thePizzeriaSequenceLeaveToTown01`, and the pass fails none: the label
  only ends Shaggy's animation. Both reach `self-test done`, exit 0.
- **The real loop** ran once on a temporary build that clicked for itself
  (not committed), starting in the Game Center:
  - the Town's film 9, then its exit to 24. Film 4 ran 241 frames in 20,003
    ms, with 0 ms waiting for its sound.
  - Scooby, Shaggy and Velma each answered. The napkin's three lines ran,
    and it went from the table to the toolbar.
  - The Town, and the Pizzeria again: the napkin still gone.
  - `item_give 1` typed in the debug console: the scarab in the toolbar.
  - The Town and back. Film 5 ran 222 frames in 18,426 ms, with 0 ms
    waiting. Bob and Edna were there, and each answered.
  - The exit to 25: film 6 ran 505 frames in 41,915 ms, with 0 ms waiting,
    then Edna and Bob talked, and the main menu came back. (Nobody was
    signed in on this run; the pass covers that.)
  - With flag 85 set by hand, the sign over the machine. It reads "Out of
    Order", where the WP calls it "closed".
  - Bob and Edna stand behind the gang by the machine, not "behind the
    counter" as the WP's criterion 6 has it.
- **Jeff's launch** (criterion 6), 2026-12-21, 19:04 to 19:10, a new
  player at Spooky, on `ca648e09b8`'s build. Asked "Did the Pizzeria look
  and sound right at your launch?", Jeff answered "Yes, all good". His log:
  - the Town, then 24 with neither item: film 4, 241 frames, 0 ms waiting
    for its sound. Scooby, Velma and Shaggy each answered. The napkin's
    sequence gave item 5 and hid picture 6. The salt and pepper played
    labels 2, 3 and 2.
  - The exit to 26, then the main menu with him signed in. Signed in again
    and back to 24: 114 hid the napkin. Then the exit to 21, and the Town's
    entrance from 24 (342).
  - `item_give 1`, typed in the Game Center rather than the Pizzeria. Then
    the Town and 24, item 1 held: the room with the Turnbuckles, and film 5,
    which he skipped after 32 frames. The napkin still gone. Edna answered
    twice and Bob once.
  - The exit to 25: 103 and film 6, 505 frames, 0 ms waiting, then the main
    menu with him signed in.
- **The grep** finds nothing.

## Step 4 — The PRs (time-box: 0:15, and about 10 minutes for each gate run)

- [x] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named.
- [x] First docs PR: the format page and the probe
      ([#478](https://github.com/barefootbetters/terraglyph-engine/pull/478)).
- [x] Fork PR opened
      ([barefootbetters/scummvm#173](https://github.com/barefootbetters/scummvm/pull/173)).
- [x] Its `terraglyph-selftest` check is green, with *Jinx* changing only
      the pre-flight's line, accepted by Jeff with an accept run. The
      self-hosted runner must be online.
- [x] Jeff merged it.
- [ ] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** Fork PR barefootbetters/scummvm#173 (`ca648e09b8`), docs PR
barefootbetters/terraglyph-engine#478.

The local gate read FAIL for all three titles on the build banner: the local
MSYS2 build has libcurl and the runner's hasn't. Past it, Showdown changed
nothing, and Phantom added `Backward seeking in GZipReadStream detected`,
from ScummVM's common code. *Jinx* changed line 63,830, the F9 line, and
added 3,730. Two of those won't be in CI's: the new banner, and a warning
that the save folder has no `timestamps` file.

The push check on `ca648e09b8` (run 50735390830) failed only on F9's line,
as it should before an accept: Showdown and Phantom 0 changed and 0 added;
*Jinx* 1 changed and 3,728 added, the new F9 line among them. Jeff's accept
run, 50960834754, failed on its first attempt when the PC crashed about a
minute into the build, not on the code; its second attempt, on the same
commit, passed all three titles and recorded the acceptance (2026-12-23
01:14 UTC). The workflow's rerun-push-check job then ran the push check
again, and its second attempt passed. Against `3844cccfd7`'s baseline the
accepted logs keep Showdown and Phantom identical, and *Jinx* changes line
63,830 and adds 3,727, ending at 67,854 lines. Jeff merged the fork PR as
`a537bac67d` and #478 as `81514b0`. The merge's gate run on `scooby-engine`, 51218226437 (`a537bac67d`), was still running when this was written. The closing docs PR is this
sheet's last box.

## Definition of done

- Every step's outcome is recorded above.
- WP-169's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-169 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The Redemption Game, the bottle game and the Food Fight.
- The Rug Booth, which the item rule serves with one more row.
- The rooms with a class of their own: 15, 20, 31 and 33.
