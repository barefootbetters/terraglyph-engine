---
layout: default
title: "EC-044: WP-170 Jinx Pyramid Center and Souvenir shop run sheet"
---

# EC-044: WP-170 *Jinx*'s Pyramid Center and Souvenir shop — run sheet

**Paired WP:** [WP-170](../work-packets/WP-170-jinx-pyramid-center-shop.md)
**Purpose:** Run WP-170 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** ✅ done 2026-12-28.

Decision D1 is the WP's, not this sheet's. The time-boxes are the executing
session's own time, set from WP-169's.

---

## Pre-flight

- [x] WP-170 is 📝 Drafted on `main`, and nobody else holds it: no other
      PR, branch or worktree in this repo or the fork names it.
- [x] D1 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-170](../reference/pre-flight-WP-170-2026-12-22.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA`,
    `Mummy.MMF`, `HD.MMP` and `HD.MMA`;
  - the two scenes' cases, and the three rooms' records;
  - the shop opening itself;
  - what overlaps on a shared layer, and what a click on Joseph reaches;
  - two damaged copies, byte by byte;
  - that no baseline line should change.
- [x] At least 1 GB free on C:.
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim, off `a537bac67d` or later and `main`.
      `C:\dev\scummvm` is untouched. The game files' hashes match the
      pre-flight's.
- [x] Fork PR [#174](https://github.com/barefootbetters/scummvm/pull/174)
      (WP-162), open at drafting, edits `terraglyph.cpp` and `.h` too: check
      whether it has merged, and start from the newest `scooby-engine`.

**Claimed 2026-12-22:** branch `wp-170-jinx-pyramid-center-shop` in the fork,
off `a537bac67d`, the newest `scooby-engine`, and `wp-170-format-and-probe`
here, off `9c7c0ae`. The hashes match. 38 GB free on C:. #174 was still open.

## Step 1 — The format and the probe (time-box: 0:15)

- [x] `docs/formats/mmfw-scripts.md`: §Scope 1, each fact with its
      address, and hex from *Jinx*.
- [x] The details the pre-flight leaves to Step 1, settled or named.
- [x] `Get-MmfwScript.ps1`: 0 faults over *Jinx*, Activity Challenge and
      *Case File #1*, and every earlier CSV unchanged.
- [x] The probe shown to fail on both damaged copies.

**Outcome:** Done. The format page has a section on the three rooms, tag 16
in a built room, the sequences that set flag 76 with no clue, the two records
no room names, and the sort before a draw. Its 18 hex rows match `Mummy.mms`.
The details left to this step:

- **Equal layers.** `0x4103E0` sorts the sprites with a merge sort of a list
  (`0x42B3D0`, `0x42B400`, the comparison `0x4103C0`), which keeps the order
  of two on one layer. Observed (code). In the shop it never shows: over
  every frame of the plant, Scooby, the pyramids and the bottles, decoded, no
  two on one layer have a pixel in common.
- **The plant and the bottles** don't cover each other: the plant is at x 224
  to 329, y 390 to 443, and the bottles' parts end at y 276. A butterfly from
  the bottles crosses the pyramids, on a higher layer.
- **The visit that gives the flashlight.** The startup pool's op 7 opens the
  toolbar, so the shop comes back with it open and the flashlight in it (a
  frame of the real loop, kept local).
- **The counter's edge pixels** are blended over Joseph by the engine, and
  look right in the real loop's frames. What the game does with a partly
  clear pixel wasn't traced here.

The probe is exit 0 with 0 faults on all three titles, and every CSV is byte
for byte as `main`'s probe writes it. Both damaged copies exit 1. `bad-count`
fails 560: nine click labels, and `SSclickPlant` has no label 5. `bad-click`
fails 553: tag 3 waits for ID 44, which room 563 hasn't.

## Step 2 — The engine (time-box: 0:10)

- [x] Scene 14 from `0x10`, scene 13 from `0x08` or `0x0C` by flag 86,
      through the room scene.
- [x] The two warnings: a missing click label, a missing picture.
- [x] The exit to 15: its sequence, then the main menu.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** Done in fork commit `7142505692`. `findGenericRoom`'s table has
a row for each scene, and `isGenericSceneBuilt` names both.
`MmfwRoom::load` gives the two warnings. A missing label still takes its
turn, and a statement that can't hold never does, as in the game.
`Check-ScummvmStyle.ps1` reports 0 source findings. Its one commit finding
is the `Co-Authored-By` trailer, as on every TerraGlyph commit.

## Step 3 — The checks (time-box: 0:20)

- [x] The scripted pass, as WP-170 §Scope 6 lists. Shown to fail with the
      shop always built from `0x08`.
- [x] The two damaged copies: each warns naming the object, and nothing
      crashes.
- [x] Earlier lines unchanged, as the pre-flight's F9 says.
- [x] Frames of the three rooms, both films, and the counter before and
      after, looked at and kept local.
- [x] The real loop driven once, from the Game Center's snack through the
      shop and the flashlight to the pyramid's door, before Jeff's launch.
- [x] Jeff at a normal launch (WP criterion 6), told the exact steps, the
      snack first.
- [x] The direct-file-API grep finds nothing.

**Outcome:** Done. Six steps of Jeff's launch weren't taken; the WP's Result
names them.

- **Jeff's launch**, 2026-12-28: "looks good, I quit the game, check the
  log". The log, 08:20 to 08:26, has the snack, both scenes, the flashlight
  and its whole film, scene 13 from 13, and the pyramid's door
  ([WP-170 §Result](../work-packets/WP-170-jinx-pyramid-center-shop.md#result)).
  A launch on 2026-12-27 went to the Town and the Pizzeria only.

- **The pass** ends `pyramid center pass: closed, 53 clicks, 0 failed`. It
  follows §Scope 6. Run twice, the whole log is the same, 73,082 lines.
- **With the shop always built from `0x08`**, the pass logs `6 failed`: the
  shop comes back with Joseph, and no flashlight is given.
- **The damaged copies.** On `bad-count`, the load warns naming 560 and
  `SSclickPlant`, and the pass fails 1 check: the plant's fourth click is no
  longer label 2. On `bad-click`, it warns naming 553 and ID 44, and the pass
  fails 9: the flashlight can't be taken. Both reach `self-test done`, exit 0.
- **The real loop** ran once on a temporary build that clicked for itself
  (not committed), as a new player starting in the Game Center:
  - the snack to Scooby, then the exit to 14, 72. The gang before the pyramid
    and the stall, with the Game Center's music kept.
  - The shop: film 17, 341 frames in 28,303 ms, 0 ms waiting for its sound.
    Joseph and the three clickables were clicked.
  - Suspects and Clues with Joseph's picture on it, and back with no film.
  - The flashlight: film 18, 374 frames in 31,042 ms, 704 ms waiting for its
    sound while another job kept the PC busy. Then scene 13 from 13, room
    574: no Joseph, no flashlight on the counter, and one in the toolbar.
  - Out, in and out again: still gone, and still one in the toolbar.
  - The pyramid's door, 128, then the main menu, the player signed in.
- **The grep** finds nothing.

## Step 4 — The PRs (time-box: 0:15, and about 10 minutes for each gate run)

- [x] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named.
- [x] First docs PR: the format page and the probe
      ([#482](https://github.com/barefootbetters/terraglyph-engine/pull/482)).
- [x] Fork PR opened
      ([barefootbetters/scummvm#186](https://github.com/barefootbetters/scummvm/pull/186)).
- [x] Its `terraglyph-selftest` check is green, with *Jinx* only gaining
      lines, accepted by Jeff with an accept run. The self-hosted runner
      must be online.
- [x] Jeff merged it.
- [ ] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** Fork PR barefootbetters/scummvm#186 (`7142505692`), docs PR
barefootbetters/terraglyph-engine#482.

The local gate, against `a537bac67d`'s baseline, read FAIL for all three
titles on the build banner alone: the local MSYS2 build has libcurl and the
runner's hasn't. Past it, Showdown changed nothing, and Phantom added
`Backward seeking in GZipReadStream detected`, from ScummVM's common code.
*Jinx* changed nothing, as F9 says, and added 5,229 lines (73,082). Two of
those won't be in CI's: the banner, and a warning that the save folder has
no `timestamps` file. A first gate run used the older `Invoke-SelfTest.ps1`
in a checkout behind `main`, which lacks the rule for the wrong-item lines
and named 13 Showdown and 19 Phantom lines; `main`'s script names none.

CI: accept run 52212382828 and the push check, 51264039271, passed on
`7142505692`: 0 lines changed in any title, and 5,227 added in *Jinx*
(73,081). WP-162's fork #174 merged on 2026-12-23; merged with it locally
and self-tested, no accepted line changed but the build banner.

Fork #186 merged as `cebb1bb221`, docs #482 as `5f285ae`. The merge's gate
run, 52344423264, passed and saved the baseline: Showdown 195,412 lines and
Phantom 200,226, both with WP-162's added lines, and *Jinx* 73,081, the
same as the accept run's. The last box is this sheet's own PR, open for
Jeff to merge.

## Definition of done

- Every step's outcome is recorded above.
- WP-170's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-170 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The Pyramid Entrance (15), which has a class of its own.
- The Sphinx Front, the Rug Booth and the mini-games.
- Scene 35, where the flashlight is used.
