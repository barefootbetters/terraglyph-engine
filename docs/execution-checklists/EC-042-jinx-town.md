---
layout: default
title: "EC-042: WP-168 Jinx Town run sheet"
---

# EC-042: WP-168 *Jinx*'s Town — run sheet

**Paired WP:** [WP-168](../work-packets/WP-168-jinx-town.md)
**Purpose:** Run WP-168 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** ✅ done 2026-12-20.

Decisions D1 and D2 are the WP's, not this sheet's. The time-boxes are the
executing session's own time, set from WP-167's.

---

## Pre-flight

- [x] WP-168 is 📝 Drafted on `main` (`36dad56`), and nobody else holds it:
      no other PR, branch or worktree in this repo or the fork names it.
- [x] D1 and D2 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-168](../reference/pre-flight-WP-168-2026-12-20.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA`,
    `Mummy.MMF`, `HD.MMP` and `HD.MMA`;
  - the scene table, and scene 21's case;
  - the Town's records, exits and entrances;
  - op 6 and the clickable's chance;
  - the ghost's sequence;
  - two damaged copies, byte by byte;
  - the line that changes.
- [x] At least 1 GB free on C:: 58 GB.
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim, off `5dfcf524b4` or later and `main`.
      `C:\dev\scummvm` is untouched. The game files' hashes match the
      pre-flight's. Both are branch `wp-168-jinx-town`, off `5dfcf524b4`
      and `36dad56`; all seven hashes match.

## Step 1 — The format and the probe (time-box: 0:15)

- [x] `docs/formats/mmfw-scripts.md`: §Scope 1, each fact with its
      address, and hex from *Jinx*.
- [x] The details the pre-flight leaves to Step 1, settled or named.
- [x] `Get-MmfwScript.ps1`: 0 faults over *Jinx*, Activity Challenge and
      *Case File #1*.
- [x] The probe shown to fail on both damaged copies.

**Outcome:** Done. The format page has the scene table, op 6, the
clickables' chance and a section on the Town. The five details:

- **The fourth argument.** `0x402480`, `0x43C650`'s one caller (at
  `0x4024C5`), reads the application's `0xC0` (`0x419DB0`) and pushes it as
  the fourth argument. The field is `theCommonApplicationData` (1665).
  Observed (code, files).
- **The ghost before op 13.** It is shown from the arrival, at label 1,
  whose frame hides all five sprites. So it draws nothing until op 6.
- **`0x423D70` and `0x423E00`.** Neither holds. `0x4064C0` sends the
  animation to the label, then starts its timer (`0x423D70`, the first
  time) or sets it for now (`0x423E00` with 0). The label's first frame
  runs at once, as the engine's `gotoLabel` does.
- **`TCscoobyCart_Mask`.** It draws with its alpha over the ghost's legs,
  in front of the gang (a frame of the real loop, kept local).
- **The labels.** The gang's outdoor `_A` animations all have 244, and
  `Daphne_A` has 27.

The probe is exit 0 with 0 faults on all three titles. Every earlier CSV
is byte for byte as `main`'s probe writes it, and `chance.csv` is new.
Activity Challenge's chances are 0, 0 and 0, and none of its rooms has
tag 7. The damaged copies exit 1. `bad-op6` fails 527: op 6 names 35,
which 538 doesn't place. `bad-tag7` fails 538: tag 7 names 99, which its
sets don't have.

## Step 2 — The engine (time-box: 0:20)

- [x] Scene 21, the application's `0x04`, through the room scene.
- [x] Op 6.
- [x] The clickable's chance, from the application's common data by slot 3.
- [x] The exits to 19, 22 and 24: their sequences, then the main menu (D2).
- [x] The `resource` line for the three chances.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** Done in fork commit `37d6efcdcd`. `findGenericRoom` gains a
row with no flag, and `isGenericSceneBuilt` names 21. A tag 7 whose
sequence the sets lack warns, naming the room, and the click plays its
label. A one-shot test hook, `MmfwRoom::forceNextDraw()`, lets the pass
force the draw. `Check-ScummvmStyle.ps1` reports 0 source findings. Its one
commit finding is the `Co-Authored-By` trailer, as on every TerraGlyph
commit.

## Step 3 — The checks (time-box: 0:20)

- [x] At `resource` level 3, the chances equal the probe's.
- [x] The scripted pass, as WP-168 §Scope 7 lists. Shown to fail with op 6
      doing nothing.
- [x] The two damaged copies: each warns naming the object, and nothing
      crashes.
- [x] Earlier lines unchanged, but for the pre-flight's F8.
- [x] Frames of the Town, its first film, the ghost and `GStownCenter`
      looked at, kept local.
- [x] The real loop driven once, from the Game Center's exit through the
      gang, the Pharaoh, the ghost and the exits, before Jeff's launch.
- [x] Jeff at a normal launch (WP criterion 6), told the exact steps.
- [x] The direct-file-API grep finds nothing.

**Outcome:** Done.

- **The chances.** The engine logs `chance Mummy.mms 1665
  theCommonApplicationData CommonApplicationData Spooky 5, Spookier 10,
  Spooktacular 20`. The probe prints the same line.
- **The pass** ends `town pass: closed, 16 clicks, 0 failed`. It follows
  §Scope 7 but for one swap: the idle tick comes after the Town's second
  entrance (one of 334 to 338), not before it. The ghost's op 9 leaves the
  room, so the idle tick needs the second visit. Its fifth tick drew
  sequence 165, after four fidgets.
- **With op 6 doing nothing**, the pass logs `the ghost isn't shown at
  label 20` and `1 failed`.
- **The damaged copies.** On `bad-op6`, op 6 warns naming
  `theTownCenterSequenceGhostScared`, and the pass fails the ghost. On
  `bad-tag7`, the room warns that `theTownCommonInfo`'s sets have no
  sequence 99. The click plays its label, and the pass fails 5 checks.
  Both reach `self-test done`, exit 0.
- **The CI run** on fork #172 (`37d6efcdcd`) matches F8. Showdown and
  Phantom change 0 lines and add 0. *Jinx* changes only line 50,468 and
  adds 3,955.
- **The real loop** ran once on a temporary build that clicked for itself
  (not committed), starting in the Game Center at Spooktacular:
  - the exit to 21 (65), then the Town's first arrival 332. Film 9 ran 229
    frames in 19,007 ms, with 0 ms waiting for its sound.
  - Each of the gang answered, and the Pharaoh played labels 2, 3 and 4.
  - On the fourth click the draw was 3, under 20. The ghost appeared behind
    the cart, and the gang played 244. `GStownCenter` ran, then the Game
    Center's entrance from 21 (51).
  - The Town again (335), and the exit to 12 (345). The Game Center (60),
    and the Town again (335).
  - The exit to 24 (349), then the main menu.

Jeff's launch, 2026-12-20, in his words: "yes, I verified steps 1-6", read
as criterion 6's six; the list he was given had seven, the Pizzeria last,
and the log shows that one too. Its log holds a new player at Spooktacular; the exit to
21, 65; 332 with music 1139 and film 9, 229 frames in 19,007 ms; the
Pharaoh's draws 77, 92, 30 and 35 (labels 2, 3, 4, 2), then 9, under 20,
for the ghost; the Game Center's entrance 51; the Town again, 336; the exit
to 12, 345, and the Game Center's 52; the Town again, 334; and the exit to
the Pizzeria, 349, then the main menu, signed in. No click on the gang is in
that log, so their lines rest on his words.

## Step 4 — The PRs (time-box: 0:15, and about 10 minutes for each gate run)

- [x] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named.
- [x] First docs PR: the format page and the probe
      ([#475](https://github.com/barefootbetters/terraglyph-engine/pull/475)).
- [x] Fork PR opened
      ([barefootbetters/scummvm#172](https://github.com/barefootbetters/scummvm/pull/172)).
- [x] Its `terraglyph-selftest` check is green, with *Jinx* changing only
      the pre-flight's line, accepted by Jeff with an accept run. The
      self-hosted runner must be online.
- [x] Jeff merged it.
- [ ] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** The local gate read FAIL for all three titles, each on the
build banner: the local MSYS2 build has libcurl and the runner's hasn't. So
"Gen 1 unchanged" rests on CI's runs, below, not on this one. Past the
banner, Showdown changed nothing; Phantom added `Backward seeking in
GZipReadStream detected`, from ScummVM's common code; and *Jinx* changed
line 50,468, the F8 line, and added 3,957, ending with `town pass: closed,
16 clicks, 0 failed` and `self-test done`. Two of those lines aren't in
CI's: the new banner, and a warning that the save folder has no
`timestamps` file.

The push check on `37d6efcdcd` (run 50678668874) failed only on F8's line, as it should before an accept.
Jeff's accept run, 50719337993, passed on all three titles: Showdown and
Phantom 0 changed and 0 added; *Jinx* 1 changed and 3,955 added, the new F8
line among them. The push check then ran again on the same commit. Its
second attempt passed Showdown and *Jinx*, but Phantom ended with exit 127
at 113,914 of its 199,368 lines: Windows logged an Application Hang (event
1002) for `scummvm.exe` at 19:23:15 local, 2026-12-20, "stopped interacting
with Windows and was closed". What set it off isn't known. The third attempt
passed all three. Jeff merged the fork PR as `3844cccfd7` and #475 as
`c93c5b5`. The merge's gate run, 50729047161, passed against the accepted
run and saved `3844cccfd7`'s baseline. Against `5dfcf524b4`'s, Showdown and
Phantom are identical, and *Jinx* changes line 50,468 and adds 3,955. The
closing docs PR is this sheet's last box.

## Definition of done

- Every step's outcome is recorded above.
- WP-168's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-168 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The Pizzeria, the Rug Booth and the Food Fight, the Town's other exits.
- The Pyramid Entrance's and the Sphinx Front's ghosts.
- `theTownCenterTimeoutStatements` (534), which no record points to.
