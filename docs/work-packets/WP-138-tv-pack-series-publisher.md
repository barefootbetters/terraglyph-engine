---
layout: default
title: "WP-138: Series, publisher and year for the TerraGlyph games in the TV app"
---

# WP-138: Series, publisher and year for the TerraGlyph games in the TV app

**Status:** 📝 Drafted (2026-12-02). [Pre-flight](../reference/pre-flight-WP-138-2026-12-02.md)
READY on the desk checks; the TV's state is checked when execution starts.
**Phase:** 5 (polish & distribution).
**Depends on:**
- [WP-132](WP-132-tv-grid-thumbnails.md) ✅: the TV pack
  (`gui-icons-tvapp.dat`) and the fork commit that loads it from the APK's
  asset root.
- [WP-118](WP-118-tv-dpad-gui-focus.md) ✅: the launcher's controls,
  the Group popup among them, reached with the remote.

**Unblocks:** the TV library sorted by series and publisher; a
game's year and series for any later screen that shows them.
**Companion EC:** — (the steps fit in [§Execution](#execution)).
**Pre-flight:** required. The packet changes what the TV build packages.
**Targets generation(s):** all four detected TerraGlyph games and the
Activity Challenge bonus disc. No engine code.
**Estimated effort:** half a day: the metadata, the script, one Windows check,
one TV build and the checks.

---

## Goal

The launcher's *Group* popup already offers Series, Publisher, Engine and Year.
For the TerraGlyph games it has nothing to group by: they fall under *No
Series*, *Unknown Publisher* and a bare `terraglyph`. After this packet the TV
pack carries their metadata, so on the TV the five TerraGlyph games group
under **Scooby-Doo**, under **The Learning Company** (as the Humongous games
group under Humongous Entertainment), under the engine **TerraGlyph**, and by
year. No fork code.

## Background

What the fork does today (`origin/scooby-engine @ c1f2825762`), read for this
draft:

- **The launcher reads every `*.xml` in every icon pack.**
  `LauncherDialog`'s constructor (`gui/launcher.cpp:229`) calls
  `listMatchingMembers(mdFiles, "*.xml")` on the GUI's icons set and parses
  each file into one `MetadataParser`. `SearchSet::listMatchingMembers`
  (`common/archive.cpp:551`) lists the matches of every archive in the set,
  not just the first, so a second pack's XML adds to the stock pack's.
- **The parser fills four tables**, keyed by id: games (`<engine>:<game>`),
  engines, series and companies (`gui/MetadataParser.cpp:70`). A later file
  overwrites an entry with the same key; new keys add.
- **Grouping reads those tables**: `LauncherSimple::groupEntries`
  (`gui/launcher.cpp:1352`) for the list, `LauncherGrid::groupEntries`
  (`:1598`) for the grid. Each uses a game's `company_id`, `series_id` and
  `year`, and the engines', series' and companies' display names.
- **The TV pack is in the icons set.** WP-132's fork commit adds the
  `gui-icons*.dat` packs `SearchMan` holds, so `gui-icons-tvapp.dat` at the
  APK's asset root is read in place. Today it holds only covers
  (`icons/<engine>-<game>.png`), built by the private identity's
  `tools/New-ThumbnailPack.ps1`.
- **What the stock pack has** (`gui/themes/gui-icons.dat`: `games.xml`,
  `engines.xml`, `series.xml`, `companies.xml`): the company `tlc` (The
  Learning Company), `he` (Humongous Entertainment), and the series `carmen`,
  `freddi`, `puttputt`. No `terraglyph` engine, no Scooby-Doo series, no
  `terraglyph:*` games.
- **The TV theme keeps the Group popup** (`laGroupPopup` in the TV layouts).
- **The parser's required attributes:** a `game` needs `id`, `name`,
  `engine_id`, `company_id`, `moby_id`, `datafiles`, `wikipedia_page` and
  `series_id`; an `engine` needs `id`, `name`, `alt_name` and `enabled`; a
  `serie` needs `id` and `name`. A missing one fails that file's parse.

## Scope

### In scope

1. **The metadata, in the private identity**, as three files beside the
   covers. Each defines only ids the stock pack lacks, and refers to the
   stock pack's `tlc` rather than redefining it, so nothing of the stock pack
   is overwritten:
   - `tvapp-engines.xml`: the engine `terraglyph`, named *TerraGlyph*;
   - `tvapp-series.xml`: the series `scoobydoo`, named *Scooby-Doo*;
   - `tvapp-games.xml`: the five `terraglyph` games in the detection table
     (`showdown`, `phantomknight`, `jinxsphinx`, `casefile1`,
     `activitychallenge`), each with its name as the detection table gives
     it, `company_id="tlc"`, `series_id="scoobydoo"` and its year. The other
     required attributes are present and empty.

   | Game id | Year | Source |
   |---|---|---|
   | `showdown` | 2000 | README's target-games table |
   | `phantomknight` | 2001 | README |
   | `jinxsphinx` | 2001 | README |
   | `casefile1` | 2002 | README |
   | `activitychallenge` | from the disc | its copyright line; left empty if the disc doesn't say |

   The publisher of every title is The Learning Company, as the README's
   target-games line says. *Case File #1*'s developer (ImageBuilder) doesn't
   change that: the launcher groups by publisher. If the Activity Challenge
   disc names another publisher, it takes that company's stock id, or none.
2. **The pack script**: `New-ThumbnailPack.ps1` stores the three files at
   the pack's root, unchanged, after checking each parses as XML and that
   every element carries the attributes the parser requires. The read-back
   check covers them as it covers the covers.
3. **A Windows check** before the TV: the pack in a scratch `iconspath`, the
   launcher grouped each way.
4. **The TV build**, installed over the current one with `adb install -r`
   (the app's data and games stay), and captures.

### Out of scope

- Metadata for games other engines run. The 54 Humongous games in the TV pack
  already have theirs in the stock pack.
- A cover or metadata for *Case File #2*: excluded (WP-005).
- Upstream submission to ScummVM's icons repository. The engine isn't
  upstream.
- The Windows preview build's packaging and any new launcher screen.

## Decisions

None open. Choices made in the draft, each reversible in one line:

- **The series' id and name:** `scoobydoo`, *Scooby-Doo*, in the stock
  pack's style (`puttputt`, *Putt-Putt*).
- **The publisher:** the stock pack's `tlc` for every title, per the README.
- **Separate file names** (`tvapp-*.xml`, not `games.xml`): the launcher
  reads any `*.xml`, and distinct names keep the pack's files from being
  mistaken for the stock pack's.

## Dependencies

- The private repo's `tv-app-identity` (`tools/New-ThumbnailPack.ps1`,
  `thumbnails/`, `assets/gui-icons-tvapp.dat`).
- A Windows build of the fork at `origin/scooby-engine` for the desk check;
  no fork change.
- WSL's Android build tree as in WP-137.
- The TCL 65Q77K over Windows `adb`.

## Execution

1. **Pre-flight**, recorded in
   [pre-flight-WP-138-2026-12-02](../reference/pre-flight-WP-138-2026-12-02.md);
   its open line, the TV's state, is checked first.
2. **The metadata and the script** on a private branch
   `wp-138-tv-pack-metadata`; the pack rebuilt by the script alone.
3. **Windows:** the rebuilt pack in a scratch `iconspath` with the stock
   pack; *Group* set to Series, Publisher, Engine and Year in turn, and the
   log checked for "Failed to parse XML file".
4. **The TV build and install**: the next versionCode, `adb install -r`.
5. **Captures on the TCL**, the grid grouped by Series and by Publisher, with
   the remote. `scummvm.ini` is backed up first and restored byte for byte.
6. **Close**: private PR, this WP and `WORK_INDEX.md`.

## Exit criteria

1. `New-ThumbnailPack.ps1` builds the pack with the three files at its root,
   byte-identical to their sources, and refuses a file that doesn't parse or
   lacks a required attribute.
2. On Windows and on the TCL, with the pack:
   - **Series:** the installed TerraGlyph games sit under *Scooby-Doo*; the
     Humongous games still sit under their stock series;
   - **Publisher:** the TerraGlyph games sit under *The Learning Company*;
   - **Engine:** they sit under *TerraGlyph*;
   - **Year:** each sits under its year.
3. No "Failed to load XML file" or "Failed to parse XML file" warning in the
   Windows log or in `logcat`.
4. Without the pack (the stock pack alone), the grouping is as before.
5. `scummvm.ini` on the TV is byte-identical after the checks.
6. The private PR with the metadata, the script and the rebuilt pack is
   merged.

## Deliverables

- Private: the three XML files, `New-ThumbnailPack.ps1`, the rebuilt
  `gui-icons-tvapp.dat`, the captures.
- Public: this WP, its pre-flight and the `WORK_INDEX.md` row. Captures that
  show the app name stay private.

## Notes

- **Leak check.** This repo carries no identity values (the app name, its
  distinctive word, the package id), as in EC-015. The metadata itself is
  public fact (titles, publisher, years) and names no app.
- **A later stock pack** that adds its own `terraglyph` engine or a
  Scooby-Doo series would be read alongside this one; whichever file parses
  last sets the shared id's name. The ids here don't clash with today's stock
  ids.
