---
layout: default
title: "EC-015: TV app theme and branding run sheet"
---

# EC-015: TV app theme and branding: build and device checks

**Paired WP:** [WP-104](../work-packets/WP-104-tv-reskin-theme-branding.md)
**Purpose:** Build WP-104 in the order that de-risks it: the fork mechanism and
the D4 overlay test first, then the theme, the art and the device check on
the TCL 65Q77K. A failed step is fixed on the WP branch before the next
starts.
**Status:** 📝 Not run. Pre-flight
[READY 2026-11-28](../reference/pre-flight-WP-104-2026-11-28.md).

**Evidence rule:** every checked box cites a screenshot, a `logcat` excerpt or
a command output captured during the run. No capture, no check. Jeff's
judgement at 3 m is quoted as his. Quoted output replaces the app's id with
`<app-id>` and never shows the app name; captures that show either stay
local.

**How the device is driven:** Windows `adb`, pinned with `-s <serial>` (the TV
is listed twice). Builds run in WSL from a script file (`wsl -u root -- bash
<file>`), with `/etc/profile.d/android-sdk.sh` sourced.

**Leak check, before every commit in the fork or the public repo:**
`git diff --cached` contains none of the private identity values (the app name, its
distinctive word, the package id).

---

## Pre-flight

- [x] D1–D7 answered (2026-11-28); pre-flight **READY**, with the WP-085
      bypass and Q1–Q3 recorded there.
- [x] Fork worktree `C:\claude-worktrees\scummvm-wp-104-tv-reskin`, branch
      `wp-104-tv-reskin`, off `origin/scooby-engine` `50e43fc735`.
- [x] TCL baseline: versionCode 26041005, density 320, 1920×1080, 16.0 GiB
      free, list view, Remastered at ≈1.67 (pre-flight §Device).
- [ ] At the start of execution: `git fetch`; if `origin/scooby-engine` moved
      in `gui/`, `dists/android/` or `backends/platform/android/`, stop and
      re-run the pre-flight (stale READY).

## Step 1: mechanism commits (time-box 1:30)

One commit per concern on `wp-104-tv-reskin`, each brand-free, each building
plain ScummVM when its inputs are unset (pre-flight engineering calls 1–6):

- [ ] 1a `dists/android/build.gradle`: `tvAppResDir` moves to the `debug`
      and `release` source sets; new optional `tvAppAssetsDir` adds assets
      there.
- [ ] 1b `backends/platform/android/android.cpp`: read `tvapp.ini` from the
      assets in `initBackend()` and register its keys as defaults, with one
      log line naming the keys (not the values); delete the grid default
      (D7).
- [ ] 1c `gui/gui-manager.cpp`: register `gui_theme` only if no default
      exists.
- [ ] 1d `gui/about.cpp`: prepend `tvapp-about.txt` lines when present.
- [ ] 1e `gui/launcher.cpp`, `engines/dialogs.cpp`: TV-path strings use
      `app_name` when set. Record each changed string for §Result.
- [ ] **Plain build** (no identity properties: pass `-PtvAppId=
      -PtvAppLabel= -PtvAppResDir= -PtvAppAssetsDir=`): `aapt2 dump badging`
      shows `org.scummvm.scummvm.debug`, label "ScummVM (debug)" and the
      `leanback_icon` banner; the APK's assets hold no `tvapp*` file
      (`unzip -l`). WP-104 exit criterion 2.

## Step 2: the D4 overlay test (time-box 0:45) — stop point

In a scratch overlay folder (not the identity folder yet), one override of
each kind: a `drawable-*/scummvm_logo.png` of a flat colour, a
`values/colors.xml` with `colorPrimary`, and a `values/strings.xml` with one
string.

- [ ] The identity build succeeds (no duplicate-resource error).
- [ ] `aapt2 dump resources` (or `apkanalyzer resources value`) shows the
      overlay's values for all three, not ScummVM's.
- [ ] On the TV, the splash shows the overlay's logo and colour (screenshot).
- [ ] **If any check fails: stop and ask Jeff** (D4's condition). Don't rename
      resources in the fork.

WP-104 exit criterion 11.

## Step 3: the theme (time-box 2:00)

In `private/tv-app-identity/theme/tvapp/`: a copy of `scummremastered` and the
`common` folders, with `THEMERC` naming the theme, then changed per the
private asset list's rows A-01 to A-18 (palette, draw steps, layout sizes,
Raleway TTFs and `OFL.txt`).

- [ ] `scummtheme.py make tvapp` builds `tvapp.zip`.
- [ ] On Windows (UCRT64 build or the WSL build's desktop target),
      `--themepath` loads it with no `ThemeParser` error and no "falling back
      to builtin" line (log excerpt).
- [ ] On the TV, via `tvapp.ini` `gui_theme=tvapp`: the theme is the default
      on first run after install (screenshot, `logcat` line from 1b).
- [ ] A non-Latin GUI language (e.g. Japanese) still renders through Noto
      (screenshot). WP-104 exit criterion 5.

## Step 4: the art (time-box 3:00)

Vector, by hand, from `C:\pcloud\BB\brand\studio-logo\mark-*.svg` (Q2). No
image generator. Masters go in the art-masters folder on pCloud (private requirements, R3).

- [ ] Playfair Display TTFs and `OFL.txt` downloaded from `google/fonts`
      (`ofl/playfairdisplay`) into the masters folder (Q3); SHA-256 recorded.
- [ ] Logo lockups A-03 and A-04 (SVG), cursor A-05, toggles A-07/A-08.
- [ ] Icon C-01 (adaptive layers) and C-02 (legacy PNGs at 80/120/160/240/320
      px), banner C-03 (five densities, the two-line name lockup), splash
      lockup C-04 (five sizes), colours C-05.
- [ ] Inkscape CLI exports match the asset list's pixel sizes (`file` or
      `Get-Item` dimensions listed).
- [ ] Build-ready files copied into `private/tv-app-identity/res/` and
      `assets/`, replacing WP-085's placeholders under the same names.

## Step 5: device check on the TCL (time-box 1:30)

Build with the identity (versionCode ≥ 26041006), `adb install -r`, launch.

- [ ] TV home row shows the new icon / banner and label (photo or Jeff's
      confirmation, quoted). WP-104 exit criterion 3.
- [ ] Screens captured: splash, library (list), library (grid), add game,
      game options, global options, in-game menu, save/load, About (whole
      scroll), Help.
- [ ] **Safe area measured:** the outermost drawn pixel on each edge of the
      library screen, against 48 dp / 27 dp (96 / 54 px at 1080).
- [ ] Text size recorded against the baseline (13 px capitals, 21 px rows).
- [ ] Jeff's 3 m check on every screen, quoted. WP-104 exit criterion 4.
- [ ] **List view by default** without clearing any app's data (forbidden):
      the TV app's `scummvm.ini` already says `gui_launcher_chooser=list` (a
      saved choice), so copy it aside with `run-as … cp`, remove only that
      line, launch, screenshot the list and check the arrows move the
      selection, then switch to the grid, relaunch, and check the grid is
      kept. Restore the copied `scummvm.ini` at the end and confirm with
      `diff`. WP-104 exit criterion 10.

## Step 6: About, licenses and close (time-box 1:00)

- [ ] About shows the header, then ScummVM's version, copyright, GPL text,
      the modification notice and the source link, then the credits (whole
      scroll captured). Exit criterion 6.
- [ ] The licenses screen lists GPLv3, `COPYING` / `COPYRIGHT` / `AUTHORS`,
      the OFL texts and third-party notices. Exit criterion 7.
- [ ] The leak check over the whole fork branch: `git log -p
      origin/scooby-engine..HEAD` has none of the private identity values.
      Exit criterion 8.
- [ ] The ScummVM team questions drafted for Jeff in the private
      `scummvm-upstream-outreach.md`. Exit criterion 9.
- [ ] WP-104 §Result written; fork PR opened into `scooby-engine`.

## Definition of done

Every box above checked with a capture, WP-104's exit criteria 2–11 met, the
fork PR open, and §Result written. Exit criterion 1 is already met.

## Out-of-scope captures

Anything seen during the run that belongs elsewhere (D-pad focus in the grid,
guided import, options simplification, Windows branding) goes in WP-104
§Notes as a follow-up, not into this branch.
