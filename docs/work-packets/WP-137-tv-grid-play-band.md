---
layout: default
title: "WP-137: A play band under square covers in the TV grid"
---

# WP-137: A play band under square covers in the TV grid

**Status:** 🚧 In progress (2026-12-02). Decision D1 answered by Jeff on
2026-12-02 ([§Decisions](#decisions)).
**Phase:** 5 (polish & distribution).
**Depends on:**
- [WP-136](WP-136-tv-grid-portrait-slots.md) ✅: the portrait slots this
  packet fills.
- [WP-135](WP-135-tv-grid-colours.md) ✅: the grid's colours, the violet
  focus strip included.
- [WP-104](WP-104-tv-reskin-theme-branding.md) (🚧): the TV app's theme. Its
  open criteria don't touch this packet.

**Unblocks:** an even grid on the TV while most covers are square.
**Companion EC:** — (the steps fit in [§Execution](#execution)).
**Pre-flight:** required. The packet adds a commit to the fork's shared GUI
code (`gui/widgets/grid.cpp`) and changes what the TV build packages, as
WP-136 did.
**Targets generation(s):** none. The grid and the theme are
engine-independent.
**Estimated effort:** half a day: the fork commit, the theme, one TV build
and the checks.

---

## Goal

The TV grid keeps its fixed portrait slots, and a square cover no longer
floats at the bottom of one with ecru above it. Each cover sits at the top of
its slot; the room left under a square cover is a band that reads "Play". A
whole portrait front still fills its slot. While the grid has the focus, the
selected game's band turns violet, as its title does. One brand-free fork
commit lets a theme ask for the band; a theme that doesn't draws the grid as
WP-136 left it.

## Background

- **Most covers are square.** Of the 85 covers in Jeff's set
  (`artwork-manifest.json` on pCloud), every one is 512 × 512; in the TV pack
  only *Phantom*'s is portrait (512 × 717, WP-136). ScummVM's downloadable
  icon packs, which load before the TV pack (WP-132 D1), are square too.
- **What WP-136 left** (fork `origin/scooby-engine` `1fbc5d5439`): 5:7 slots
  with each cover bottom-centred, so a square cover sits under a strip of
  ecru as tall as two sevenths of the slot. On the TV at four per row that
  strip is about 100 px over every square cover.
- **What the code has to draw it with:** the slot's height
  (`_thumbnailHeight`), the cover's rectangle in `GridItemWidget::drawWidget`,
  the theme's tile colour (`kThumbnailBackground`) and the focused title's
  strip (`kTextInversionFocus` with `kFontColorGridItem`, which draws the
  theme's `griditem_title_focus`, WP-135).

## Scope

### In scope

1. **The fork commit**, brand-free. A new optional layout variable,
   `Globals.Grid.PlayBand`, read only alongside
   `Globals.Grid.ThumbnailHeightPercent`. When a theme sets it to 1:
   - each cover is drawn at the top of its slot, centred across it; a game
     with no cover gets a square holding its title, as a cover would;
   - where a cover leaves at least a line and a margin below it, a band
     fills the rest of the slot. The cover and the band share one tile
     (`kThumbnailBackground`), and the band reads "Play" (translatable,
     bold, centred);
   - while the grid has the focus, the selected entry's band is drawn as
     its focused title is (`kTextInversionFocus`); a missing game's band
     text is greyed (`kStateDisabled`);
   - the badges, the demo overlay and the dimming stay on the cover.

   When a theme doesn't set it, nothing changes from WP-136. No stock theme
   file changes.
2. **The TV theme**, in the private `assemble_theme.py`: `Grid.PlayBand = 1`.
3. **The TV build**, installed over 26041072 with `adb install -r` (the
   app's data and games stay), and captures.

### Out of scope

- What OK does. OK still opens the game's tray (WP-118 §5, Jeff's call on
  2026-11-30); the band is a label and a focus cue, not a second control.
- Three per row, the smaller header, the remote legend and the button row,
  each on the redesign page's list.
- Re-cutting the square covers as portrait fronts.
- The Windows preview and upstream submission.

## Decisions

Answered by Jeff on 2026-12-02 ([DECISIONS.md](../ai/DECISIONS.md#2026-12-02--wp-137-decision-a-play-band-under-square-covers)).

- **D1, the square covers in portrait slots:** keep the fixed portrait slot
  and put text such as "Play" below the square images. *Answered: "Most of
  the images are square … so I feel we keep a fix portrait cell size and
  below the square images we have text such as 'Play'".*

## Dependencies

- The fork at `origin/scooby-engine` `1fbc5d5439`; a worktree from
  `tools/New-ForkWorktree.ps1 -Branch wp-137-grid-play-band`.
- The private repo's `tv-app-identity` (`assemble_theme.py`,
  `Build-TvAppTheme.ps1`).
- WSL's Android build tree as in WP-136.
- The TCL 65Q77K over Windows `adb`, on 26041072 (`2026.4.1-wp136.1`).

## Execution

1. **Pre-flight**, recorded in `docs/reference/pre-flight-WP-137-<date>.md`.
2. **The fork commit** on `wp-137-grid-play-band`.
3. **The theme**: the variable in the generated layout and `tvapp.zip`.
4. **The TV build and install**: versionCode 26041073, `2026.4.1-wp137.1`.
5. **Captures on the TCL**: the grid with a square cover selected; with
   *Phantom* selected; the grid under the stock Remastered theme (set
   through `run-as` in `scummvm.ini`, backed up first and restored byte for
   byte).
6. **Close**: fork PR, private PR, the redesign page, this WP and
   `WORK_INDEX.md`.

## Exit criteria

1. The fork commit is merged on `scooby-engine`. The Android build has no
   new warnings in the changed files.
2. On the TCL with the TV theme, measured in a capture: every cover's top is
   on one line; each square cover has a band below it reading "Play", on the
   same tile; *Phantom*'s whole front fills its slot with no band; the
   selected game's band is violet; the badges sit on the covers.
3. On the TCL with the stock Remastered theme, the grid is as before.
   `scummvm.ini` is byte-identical after the check.
4. No "Missing data asset" or layout warnings in `logcat` from the change.
5. The private PR with the theme and the rebuilt `tvapp.zip` is merged.

## Deliverables

- Fork: one commit in `gui/` (PR on `barefootbetters/scummvm`).
- Private: `assemble_theme.py`, the regenerated layout, `tvapp.zip`, the
  captures on the redesign page.
- Public: this WP, its pre-flight, the `WORK_INDEX.md` row, the
  `DECISIONS.md` entry. Captures that show the app name stay private.

## Notes

- **Leak check.** The fork commit and this repo carry no identity values
  (the app name, its distinctive word, the package id), as in EC-015.
