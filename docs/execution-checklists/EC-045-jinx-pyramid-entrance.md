---
layout: default
title: "EC-045: WP-171 Jinx Pyramid Entrance run sheet"
---

# EC-045: WP-171 *Jinx*'s Pyramid Entrance — run sheet

**Paired WP:** [WP-171](../work-packets/WP-171-jinx-pyramid-entrance.md)
**Purpose:** Run WP-171 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** Done, 2026-12-28 to 2026-12-30.

Decisions D1 and D2 are the WP's, not this sheet's. The time-boxes are the
executing session's own time, set from WP-170's.

---

## Pre-flight

- [x] WP-171 is 📝 Drafted on `main`, and nobody else holds it: no other
      PR, branch or worktree in this repo or the fork names it.
- [x] D1 and D2 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-171](../reference/pre-flight-WP-171-2026-12-28.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA`,
    `Mummy.MMF`, `HD.MMP` and `HD.MMA`;
  - the scene's case and class, and the room's records;
  - the doorway's seven statements, slot 18 and flags 24 and 25;
  - the ghost, and what overlaps on a shared layer;
  - two damaged copies, byte by byte;
  - the one baseline line that changes.
- [x] At least 1 GB free on C:. It had 7.1 GB at drafting.
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim, off `cebb1bb221` or later and `main`.
      `C:\dev\scummvm` is untouched. The game files' hashes match the
      pre-flight's.
- [x] `tools/Invoke-SelfTest.ps1` and `Get-MmfwScript.ps1` are run from the
      docs worktree, not from `C:\dev\scooby-engine`.

## Step 1 — The format and the probe (time-box: 0:15)

- [x] `docs/formats/mmfw-scripts.md`: §Scope 1, each fact with its
      address, and hex from *Jinx*.
- [x] The details the pre-flight leaves to Step 1, settled or named.
- [x] `Get-MmfwScript.ps1`: 0 faults over *Jinx*, Activity Challenge and
      *Case File #1*, and every earlier CSV unchanged.
- [x] The probe shown to fail on both damaged copies.

**Outcome:** Done. The format page has a section on the Pyramid Entrance. The
probe's two new checks: 0 faults over the three archives, and every CSV as
before. It fails both damaged copies, naming 607 and 611; the probe before it
passed both. The details left to this step:

- **The sky and the bush** share layer 701. Over every frame of the 35
  pictures decoded, no two on one layer have a pixel in common.
- **The toolbar between two snacks** stays open, and the refresh shows the new
  count. With slot 0 at 0 and more wanted it stays open too.
- **A second snack while the first is being eaten** isn't taken: busy.

## Step 2 — The engine (time-box: 0:10)

- [x] Scene 15 from `0x14`, through the room scene.
- [x] The snack rule, `0x4558C0`, for scene 15 only.
- [x] The two warnings: a statement's exit, an exit set's scene.
- [x] The exit to 16: its sequence, then the main menu.
- [x] `snack_give`.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** Done in fork commit `a995f8c6d3`, 6 files.
`findGenericRoom`'s table has a row for scene 15. `clickSnack` follows
`0x4558C0` there and is as before elsewhere. `MmfwRoom::load` gives the two
warnings. `Check-ScummvmStyle.ps1` reports 0 source findings. Its one commit
finding is the `Co-Authored-By` trailer, as on every TerraGlyph commit.

## Step 3 — The checks (time-box: 0:20)

- [x] The scripted pass, as WP-171 §Scope 8 lists. Shown to fail with scene
      15's snack as every other room's.
- [x] The two damaged copies: each warns naming the object, and nothing
      crashes.
- [x] Earlier lines as the pre-flight's F9 says.
- [x] Frames of the room, both first-click films, the ghost over the gang
      and the toolbar between two snacks, looked at and kept local.
- [x] The real loop driven once, from the Game Center's snack to the main
      menu and through the ghost, before Jeff's launch.
- [x] Jeff at a normal launch (WP criterion 6), told the exact steps and
      where each exit is; its log read before it is recorded.
- [x] The direct-file-API grep finds nothing.

**Outcome:** Done, but for the parts of Jeff's launch that weren't tried; the
WP's Result names them.

- **The pass** ends `pyramid entrance pass: closed, 48 clicks, 0 failed`.
  Three runs are identical, 79,361 lines.
- **With scene 15's snack as every other room's**, it logs `20 failed`.
- **The damaged copies**: `bad-exit` warns naming 607, 8 failed; `bad-first`
  warns naming 611, 3 failed. Both reach `self-test done`.
- **The real loop**, driven by a temporary build that clicked for itself: the
  snack, the Pyramid Center, both films (5,075 and 9,390 ms), four snacks,
  the doorway, the main menu, back in, out to 14 and in, the sky, the ghost,
  and the Game Center.
- **Frames looked at**: the room, both films, the toolbar between snacks, the
  sky's comet, the ghost over the gang and the animation after it.
- **Jeff's launch**, 2026-12-29, 19:01 to 19:06
  ([WP-171 §Result](../work-packets/WP-171-jinx-pyramid-entrance.md#result)).
- **The grep** finds nothing.

## Step 4 — The PRs (time-box: 0:15, and about 10 minutes for each gate run)

- [x] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named.
- [x] First docs PR: the format page and the probe.
- [x] Fork PR opened.
- [x] Its `terraglyph-selftest` check is green, with *Jinx* changing only
      F9's line and gaining lines, accepted by Jeff with an accept run. The
      self-hosted runner must be online.
- [x] Jeff merged it.
- [ ] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** Fork PR barefootbetters/scummvm#204 (`a995f8c6d3`), docs PR
barefootbetters/terraglyph-engine#487.

The local gate, against `58206fb52b`'s baseline, read FAIL for all three
titles on the build banner: the local MSYS2 build has libcurl and the
runner's hasn't. Past it, Showdown changed nothing, and Phantom added
`Backward seeking in GZipReadStream detected`, from ScummVM's common code.
*Jinx* changed F9's one line.

The push's check waited a day for the runner, which was off, and GitHub
cancelled it on 2026-12-29. Accept run 52671037627, that evening on the same
commit, passed and started it again, and it passed too: *Jinx* changes F9's one line and gains 6,280 (79,360). Gen 1 is
unchanged in the accept run. In the push check one Phantom line, the window's
size at start-up, also changed.

Fork #204 merged as `1d078e9d13`, docs #487 as `11bd4c5`. The merge's gate
run, 52881934167, passed and saved the baseline: Showdown 195,412 lines and
Phantom 200,226, both byte for byte as before, and *Jinx* 79,360, the same
count as the accept run's. The last box is this sheet's own PR, open for
Jeff to merge.

## Definition of done

- Every step's outcome is recorded above.
- WP-171's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-171 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The Pyramid Interior (16), behind this door.
- The Food Fight (19) and the Redemption Game (26), which give snacks.
- The Sphinx Rear (33), whose snack rule is this one with slot 20.
- The Sphinx Front (34), the last Game Center exit not built.
