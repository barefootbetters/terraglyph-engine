---
layout: default
title: "EC-046: WP-172 Jinx Pyramid Interior run sheet"
---

# EC-046: WP-172 *Jinx*'s Pyramid Interior — run sheet

**Paired WP:** [WP-172](../work-packets/WP-172-jinx-pyramid-interior.md)
**Purpose:** Run WP-172 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** Done, 2026-12-30 to 2026-12-31.

Decision D1 is the WP's, not this sheet's. The time-boxes are the executing
session's own time, set from WP-171's.

---

## Pre-flight

- [x] WP-172 is 📝 Drafted on `main`, and nobody else holds it: no other
      PR, branch or worktree in this repo or the fork names it.
- [x] D1 confirmed by Jeff (merging the draft confirms it), then recorded in
      the WP and logged in [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-172](../reference/pre-flight-WP-172-2026-12-30.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA`,
    `Mummy_01.MMF`, `HD.MMP` and `HD.MMA`;
  - the scene's case, and both rooms' records;
  - the torch, the ushabti and flag 78;
  - the background's layer, at all ten calls;
  - what overlaps on a shared layer;
  - two damaged copies, byte by byte;
  - the three baseline lines that change.
- [x] At least 1 GB free on C:. It had 95 GB at drafting.
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim, off `1d078e9d13` or later and `main`.
      `C:\dev\scummvm` is untouched. The game files' hashes match the
      pre-flight's.
- [x] `tools/Invoke-SelfTest.ps1` and `Get-MmfwScript.ps1` are run from the
      docs worktree, not from `C:\dev\scooby-engine`.

## Step 1 — The format and the probe (time-box: 0:15)

- [x] `docs/formats/mmfw-scripts.md`: §Scope 1, each fact with its
      address, and hex from *Jinx*.
- [x] The background's layer corrected everywhere the page gives it.
- [x] The details the pre-flight leaves to Step 1, settled or named.
- [x] `Get-MmfwScript.ps1`: 0 faults over *Jinx*, Activity Challenge and
      *Case File #1*, and every earlier CSV unchanged.
- [x] The probe shown to fail on both damaged copies.

**Outcome:** Done. The format page has a section on the Pyramid Interior, and
gives a background's layer as 0. The probe's two new checks: 0 faults over the
three archives, and all 39 CSVs as the probe before it writes them. It fails
both damaged copies, naming 704 and 689; the probe before it passed both. The
details left to this step:

- **The strip the exits to 15 and 18 share** is 18's: of two sprites on one
  layer, the game asks the one made last first (`0x4103E0`).
- **A hidden animation** stops with its sounds, and starts at label 1 when
  shown again (`0x406170`). The unlit torch doesn't crackle.
- **The music** plays on between 16 and 18.

## Step 2 — The engine (time-box: 0:10)

- [x] Scene 16 from `0x18` or `0x1C`, by flag 78, through the room scene.
- [x] The background at layer 0, in the room's draw list, the console's text
      and the comments.
- [x] The two warnings: a first-time entrance's scene, a scene with no case.
- [x] The exit to 20: its sequence, then the main menu.
- [x] The passes of WP-167 and WP-171 expect scene 16 built.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** Done in fork commit `56415c928b`, 6 files. `findGenericRoom`'s
table has a row for scene 16. `MmfwRoom::compose` draws the background at
layer 0. `MmfwRoom::load` gives the two warnings. Beyond the list, a hidden
animation no longer runs, and exits on one layer are asked last first, as
Step 1 found. `Check-ScummvmStyle.ps1` reports 0 source findings. Its one
commit finding is the `Co-Authored-By` trailer.

## Step 3 — The checks (time-box: 0:20)

- [x] The scripted pass, as WP-172 §Scope 7 lists. Shown to fail with the
      background back at layer 100.
- [x] The two damaged copies: each warns naming the object, and nothing
      crashes.
- [x] Earlier lines as the pre-flight's F9 says. (27 change, not its three:
      see Step 4.)
- [x] Frames of the hall dark and lit, both films, and the hall without
      Daphne, looked at and kept local.
- [x] The real loop driven once, from the Pyramid Entrance through both rooms
      and the Servants Chamber to the main menu, before Jeff's launch.
- [x] Jeff at a normal launch (WP criterion 6). Every step names its room.
      Jeff's log read before it is recorded.
- [x] The direct-file-API grep finds nothing.

**Outcome:** Done, but for the parts of Jeff's launch that weren't tried; the
WP's Result names them.

- **The pass** ends `pyramid interior pass: closed, 26 clicks, 0 failed`.
- **With the background back at layer 100**, it logs `1 failed`: the lit hall
  doesn't show.
- **The damaged copies**: `bad-arrival` warns naming 704, 4 failed;
  `bad-scene` warns naming 689, step 6, 1 failed. Both reach `self-test done`.
- **Earlier lines**: F9's three change, and 24 it doesn't name; Step 4.
- **The real loop**, driven by a temporary build that clicked for itself: the
  Pyramid Entrance, the first film, the dark hall, the carving, the ushabti,
  the Servants Chamber, the lit hall, out to 15 and in, the torch and its
  film, the hall without Daphne, the ground that keeps them there, the
  Servants Chamber without her, and the main menu. A second, shorter drive
  clicked the carving and the left door in the lit hall.
- **Frames looked at**: the hall dark, lit and without Daphne, both films, and
  the Servants Chamber with and without her.
- **Jeff's launch**, 2026-12-31, 07:06 to 07:32
  ([WP-172 §Result](../work-packets/WP-172-jinx-pyramid-interior.md#result)).
- **The grep** finds nothing.

## Step 4 — The PRs (time-box: 0:15, and about 10 minutes for each gate run)

- [x] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named.
- [x] First docs PR: the format page, the probe and D1's log entry.
- [x] Fork PR opened.
- [x] Its `terraglyph-selftest` check is green, with *Jinx* changing only
      F9's lines and gaining lines, accepted by Jeff with an accept run. The
      runner must be on within a day of the push.
- [x] Jeff merged it.
- [x] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** Fork PR barefootbetters/scummvm#212 (`56415c928b`), docs PR
barefootbetters/terraglyph-engine#490.

The local gate, against `1d078e9d13`'s baseline, read FAIL for all three
titles on the build banner: the local MSYS2 build has libcurl and the
runner's hasn't. Past it, Showdown changed nothing, and Phantom added
`Backward seeking in GZipReadStream detected`, from ScummVM's common code.

*Jinx* changed 27 lines: F9's three, and 12 pairs of `Mummy.MMP` being opened
in the Game Center's checks. Those are pictures of the jade ushabti's sparkle,
animation 35, which ran on, unseen, once Fred had the ushabti. A build with
hidden animations running again brings the 24 back and changes only F9's
three. No picture's MD5 changes.

The push check, 52988178482, passed Gen 1 with no line changed, and failed
*Jinx* on the 27. Accept run 52992809166, on the same commit, passed with the
same diff and started the push check again, and it passed too: *Jinx* changes
the 27 and gains 4,484 (83,817).

Fork #212 merged as `76dad17df8`, docs #490 as `6f4501a`. The merge's gate
run, 52997593733, passed and saved the baseline: Showdown 195,412 lines and
Phantom 200,226, both byte for byte as before, and *Jinx* 83,817, as
accepted. The last box is this sheet's own PR, open for Jeff to merge.

## Definition of done

- Every step's outcome is recorded above.
- WP-172's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-172 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The King's Chamber (20), its own class, and the chase (17), which give
  Daphne back.
- The Boat Dock (28), whose two exits also overlap on one layer.
- The Sphinx Front (34), the last Game Center exit not built.
