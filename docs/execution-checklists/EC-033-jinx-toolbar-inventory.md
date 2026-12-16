---
layout: default
title: "EC-033: WP-159 Jinx toolbar and inventory run sheet"
---

# EC-033: WP-159 *Jinx*'s toolbar and inventory — run sheet

**Paired WP:** [WP-159](../work-packets/WP-159-jinx-toolbar-inventory.md)
**Purpose:** Run WP-159 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** done 2026-12-15.

Decisions D1 and D2 are the WP's, not this sheet's. Where a step depends on
one, it names it.

---

## Pre-flight

- [x] WP-159 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1 and D2 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-159](../reference/pre-flight-WP-159-2026-12-14.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA`,
    `HD.MMA` and `HD.MMP`;
  - the toolbar's record, its types and its refresh;
  - the toolbar's IDs and what each one does;
  - the inventory, snack and help states;
  - the hints as `HD.MMA` sounds;
  - ops 7, 8, 10 and 12;
  - where the items, the snack count and the Diary sit in the save;
  - two damaged copies, byte by byte, both past byte 5,000;
  - the lines that change.
- [x] At least 1 GB free on C:.
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip holds WP-158's merge, and the game files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 1:15)

- [x] WP-159 §Scope 1 in `mmfw-scripts.md`, each with its address: the
      toolbar's record and types, the IDs and clicks, the three states, tag
      12's lines, ops 7, 8, 10 and 12, the hints as sounds. Hex from
      *Jinx*.
- [x] The details the pre-flight leaves to Step 1, settled or named.
- [x] `Get-MmfwScript.ps1` checks §Scope 2, with 0 faults on all three
      titles.
- [x] The probe shown to fail on both damaged copies.

**Outcome:** done 2026-12-14. Docs worktree
`wp-159-jinx-toolbar-inventory-exec` from `main` `bbc3aa8`; fork worktree
`wp-159-jinx-toolbar-inventory` from #143's merge `219798bbcc`. The format
page gains *The toolbar*: `ToolbarScene`'s 11 tags and the 7 types they
name, the slide, the refresh, the buttons, the cursor, the three states and
ops 7, 8, 10 and 12. The pre-flight's five open details are settled there:
the slide opens from −520 in 35 ticks and shuts in 51; the IDs; help's
cursors 101 and 160; the hint fields of `ExitMolecule` and `PictureObject`;
and a click on the background, which is the wrong item in the inventory and
snack states and ends help with nothing said. Three rooms' still pictures
have hints (431, 426, 442), which the packet had put at none. The
probe: 0 faults over *Jinx* (toolbar 78 of 78), Activity Challenge (39 of
39) and *Case File #1* (Gen 3). bad-item and bad-hint each fail naming the
object, exit 1. Docs
[#447](https://github.com/barefootbetters/terraglyph-engine/pull/447)
opened.

## Step 2 — The toolbar, its buttons and the ops (time-box: 2:00)

- [x] The toolbar built from tag 9 and drawn; the Mystery Machine opens and
      shuts it; the refresh shows the items, the snack count and the Diary.
- [x] The buttons by ID; the main menu button's sound, save and menu;
      Suspects and Clues, and the Diary, per D1.
- [x] Ops 7 (with its pairs and the toolbar), 8, 10 and 12.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** done 2026-12-14, with two fixes after Jeff's launches. The
toolbar, its buttons, the refresh and the ops run in `mmfw_room` and
`mmfw_sequence`. TerraGlyph-only build: exit 0, no warning or error lines.
The two fixes: the snack box's key 0 callback (`0x4428E0`), without which
its shake ended with the box hidden (`ed3fda582b`); and the snack count's
layer, 211 and not 202, which had put it under the box's picture
(`7a81ab3d61`).

## Step 3 — The states and the checks (time-box: 2:30)

- [x] The inventory state: the item's cursor, the pool first, else tag
      12's next line and the item back.
- [x] The snack state and the help state, with Scrappy talking (D2).
- [x] At `resource` level 3, the lines for the newly checked types equal
      the probe's.
- [x] The scripted pass at `graphics` level 3, as WP-159 §Scope 8 lists.
      Shown to fail with the snack state taking Fred.
- [x] The two damaged copies: each warns naming the object, and the room
      carries on without crashing.
- [x] WP-158's lines unchanged, but for the pre-flight's F11.
- [x] Jeff at a normal launch (WP criterion 6), told the exact steps.
- [x] The direct-file-API grep finds nothing.

**Outcome:** done 2026-12-15. At the final commit, 78 `toolbar`, 977 `room`
and 19 `clicks` lines equal the probe's CSVs, 0 differ. The pass logs
`toolbar pass: closed, 39 clicks, 0 failed`. It was shown to fail with the
snack state taking Fred (3 failed), without the key 0 callback (1 failed)
and with the old digit layer (1 failed). The two damaged copies, rerun on
the final commit: each fails its own line, warns naming the statue's
picture or Fred's hint, and reaches `self-test done`. WP-158's lines: 114
change, not F11's 70 at most (WP-159 §Result). Jeff at four launches: the
first two each found one of Step 2's bugs; the third fed Scooby; the fourth opened
the toolbar, used the statue on Fred, asked Scrappy about Velma and clicked
Suspects and Clues. The no-snack line and the Diary are the pass's alone.
The direct-file-API grep finds nothing.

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

**Outcome:** done 2026-12-15 but this PR's merge. Local gate against
WP-158's run (`219798bbcc`), at the first commit: Showdown 106 s and
Phantom 105 s, 0 changed, 0 added. *Jinx* at the final commit: 31 s, 114
changed, 2,058 added. Docs
[#447](https://github.com/barefootbetters/terraglyph-engine/pull/447)
merged (`065bebf`). Fork
[#145](https://github.com/barefootbetters/scummvm/pull/145): the final
push run (49565657197) failed on *Jinx*'s changed lines alone, Showdown
and Phantom passing. Jeff's accept run (49599099047) passed on all three,
and the push run's second attempt passed too: Showdown 83 s, Phantom 93 s,
*Jinx* 33 s and 51,727 lines. Jeff merged it (`31b0654583`). This closing
PR is the last box.

## Definition of done

- Every step's outcome is recorded above.
- WP-159's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-159 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The films: their format and decoder (WP-157 D1). Jeff noticed them missing
  again at WP-159's first launch.
- Suspects and Clues (scene 10) and the Diary (scene 11), each a packet
  (D1).
- The passes check flags and log lines; a look at the composed frames found
  what they missed. A frame dump in the self-test would make that a step.
- Activity Challenge's toolbar, checked by the probe only.
