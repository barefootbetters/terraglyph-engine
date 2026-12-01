---
layout: default
title: "EC-019: Game thumbnails in the TV app's grid run sheet"
---

# EC-019: Game thumbnails in the TV app's grid — run sheet

**Paired WP:** [WP-132](../work-packets/WP-132-tv-grid-thumbnails.md)
**Purpose:** Run WP-132 in a fixed order, recording each step's outcome as
it's done.
**Status:** not started.

---

## Pre-flight

- [ ] WP-132 is 📝 Drafted on `main` (D1–D4 answered 2026-11-30), and
      nobody else holds it: no open PR, branch or worktree names it.
- [ ] Remove the preview pack left on the TV on 2026-11-30
      (`files/icons/gui-icons-preview.dat`, through `run-as`), and confirm
      the grid is back to grey tiles for the TerraGlyph games.
- [ ] Write `docs/reference/pre-flight-WP-132-<date>.md`:
  - the fork pin;
  - whether `SearchMan` lists a `gui-icons*.dat` at the APK's asset root on
    the TCL, and where the default `gui-icons.dat` falls in the same list;
  - the loading order D1 gives (`iconspath` packs, then `SearchMan` packs,
    then the default file);
  - the risks: the default file loaded twice, a downloaded pack, the
    `MD5SUMS` extraction.
- [ ] Create a fork worktree with `tools/New-ForkWorktree.ps1` (D1 (a) or
      (c)). Never switch branches in `C:\dev\scummvm`.
- [ ] Record the TV's current versionCode; the new build goes above it.

## Step 1 — The fork mechanism (time-box: 2:00)

- [ ] The D1 change, upstream-ready, one concern in one commit.
- [ ] On Windows (GCC, MSYS2 UCRT64): a pack placed where the change reads
      it shows its thumbnail; with no pack, `--debuglevel=2` lists the same
      packs as before.

**Outcome:**

## Step 2 — Covers and the pack script (time-box: 1:30)

- [ ] The covers D2 names and the manifest, copied into the private
      identity's `thumbnails/` byte for byte. *Phantom*'s is the English
      retail front (D4), or the German one, noted, as WP-132 criterion 2
      allows.
- [ ] `tools/New-ThumbnailPack.ps1` (PowerShell 7) with its `gameid` map:
      size and PNG colour-type checks (2 or 6), the zip
      `assets/gui-icons-tvapp.dat` with `icons/terraglyph-<gameid>.png`
      entries.
- [ ] The pack's entries are byte-identical to the covers (WP-132
      criterion 4).

**Outcome:**

## Step 3 — TV build and check (time-box: 2:00)

- [ ] clang build with FreeType and the private identity, no new warnings
      in the changed file; `adb install -r` only, never clear data.
- [ ] Captures at 4 and 3 per row: each thumbnail shows, at 256 px at 4 per
      row, nothing lost under the flag or platform icon (criterion 3).
- [ ] The update install shows the thumbnails without a reinstall
      (criterion 5).
- [ ] If the app offers an icon download, the thumbnails still show with a
      downloaded pack in `iconspath`.
- [ ] `scummvm.ini` byte-identical before and after any change made for the
      check.

**Outcome:**

## Step 4 — Plain build (time-box: 0:45)

- [ ] With the identity unset: no `gui-icons-tvapp.dat` in the APK
      (`unzip -l`), and the grid's tiles unchanged (criterion 6).

**Outcome:**

## Step 5 — Close (time-box: 1:00)

- [ ] Fork PR into `scooby-engine`, ScummVM-style commit, brand-free (grep
      every staged diff for the app's name, its distinctive word and the
      package id).
- [ ] Private PR: covers and manifest, script and map, pack, README
      specification.
- [ ] WP-132 §Result, this EC, the WORK_INDEX row.

**Outcome:**

## Definition of done

- Every step's outcome recorded, WP-132's exit criteria met, its status
  updated.

## Out-of-scope captures

-
