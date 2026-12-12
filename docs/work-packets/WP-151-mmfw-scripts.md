---
layout: default
title: "WP-151: The MMFW scripts (Gen 2)"
---

# WP-151: The `MMFW` scripts, and Jinx's main menu built from them (Gen 2)

**Status:** ✅ Done (2026-12-11), [Result](#result): all nine criteria met. D1–D3 [decided](#decisions) 2026-12-11. Pre-flight [READY](../reference/pre-flight-WP-151-2026-12-11.md) 2026-12-11.
**Phase:** 3 (resource loading; first Gen 2 scene data)
**Depends on:** WP-148 ✅ (`MmfwArchive`), WP-149 ✅ (pictures and the Gen 2 window), WP-150 ✅ (sounds)
**Unblocks:** every Gen 2 scene: the title screen, the menus, the rooms; the animation steps; *Case File #1*'s scripts, which use the same layout
**Companion EC:** [EC-025](../execution-checklists/EC-025-mmfw-scripts.md)
**Pre-flight:** Yes. The packet locks facts in `docs/formats/`, commits a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*. Activity Challenge (Gen 2) and *Case File #1* (Gen 3) per D3.
**Estimated effort:** One session, about 6 hours (EC-025's time-boxes).

---

## Goal

The engine reads every object in Jinx's `Mummy.mms`, exactly as the probe
does, and builds the main menu from the object that describes it, not from
a picture name written into the code. It is the first Gen 2 scene data in the
fork.

## Background

[WP-148](WP-148-mmfw-archive.md) gives each member's bytes by index.
[mmfw-container](../formats/mmfw-container.md) leaves the scripts' 64,959-byte
block, and their members, as Unknown. WP-150 left open which music goes with
the menu, because that is in the scripts.

**What drafting found (2026-12-11).** The scripts aren't a bytecode for game
logic. The game's scenes are C++ classes (`SceneMainMenu`,
`SceneTitleScreen` and others, by their RTTI names). `Mummy.mms` is the data
those classes are built from: a database of typed objects, with its own
schema in the block.

| Archive | Types | Types used | Objects | `Animation` objects | Animation steps |
|---|---|---|---|---|---|
| Jinx `Mummy.mms` | 104 | 99 | 1,666 | 134 | 74,389 |
| Activity Challenge `Bonus.mms` | 89 | 76 | 380 | 52 | 26,318 |
| *Case File #1* `Museum.MMS` | 125 | 92 | 1,195 | 105 | 66,553 |

### The block

It starts at the end of the offset table (`0x1A30` in `Mummy.mms`, `0x618`
in `Bonus.mms`, `0x12D4` in `Museum.MMS`). It is read by `0x41A180` in
Jinx's `Scooby.exe` (slot 4 of the scripts class's vtable at `0x47719C`).
Little-endian throughout.

| Size | Field | Evidence |
|---|---|---|
| 2 | version, must be 12 (else error 4) | code (`0x41A180`); 12 in all three |
| 2 | the strings' Mac script, −1 for none (`FF FF` in all three) | code (`0x419820`) |
| 2 | Unknown (`FF FF` in all three) | code reads it |
| 4 | *base*, the first object a negative reference reaches: 1 in Jinx, 2 in Activity Challenge, 905 in *Case File #1* | code (`0x419DB0`) |
| 4 | how many objects it reaches: 1,665, 378 and 290, so *base* + this − 1 is the last object | data |
| 2 | *idOffset*, added to a reference's archive ID: 0 in all three | code (`0x419DB0`) |
| 2 | T, the number of types | code; 104, 89, 125 |
| T × 2 | each type's record size in bytes | code; data (see Members) |
| 2, 4 | the type-name count and the byte length of the names | code |
| count × 4 | each name's offset | code |
| length | the type names, NUL-ended (`Animation`, `ExitMolecule`, …, `MummyApplication`) | code; data |
| N × 4 | each object's record count | code; data |
| N × 2 | each object's type | code; data |
| 2, 4, N × 4, length | the object names, as for the types (`theMummyApplication`, `Daphne_A`, …) | code; data |

The block ends exactly at the first member in all three archives. The game
also has a writer for the same layout (`0x41A5D0`), so the file could be
saved back. Nothing in the shipped game is known to call it.

### Members

Member *i* is object *i*: its record count times its type's record size.
Two types add NUL-ended strings after the records. `Animation` adds its own
name, and `SceneSplashScreen` adds file names (`TLCLOGO.AVI`, `WBLOGO.AVI`,
`IBSLOGO.AVI` in Jinx). Every one of the 3,241 members of the three archives
fits this, with no byte left over.

The records are packed with 2-byte alignment (a 4-byte field can sit at
offset 2). Their fields aren't in the schema, only their sizes. The game's
code gives them.

### References

From the game's code (`0x419DB0`, `0x412CA0`), checked in all three titles
by the pre-flight (F2):

- **An object field** holds an i32 *v*. 0 is none. A negative *v* is the
  object number *base* + |*v*| − 1, and a positive one is *v* − 1. The
  number's archive ID is its quotient by `0x7FFF` plus *idOffset*, and its
  member is the remainder. Jinx's base is 1, so there −*i* is object *i*:
  object 0, `theMummyApplication`, is 51 such references, one for each scene
  and a few shared objects (`theMainMenuScene`, `theTitleScene`,
  `theGameCursors`, …). Activity Challenge's base is 2, so its −326 is
  object 327.
- **A resource field** holds a u32. `FFFFFFFF` is none. Otherwise the
  archive's ID (WP-148's `0x18`) is the high 16 bits and the member's index
  the low 16. The field's type says whether it names a picture or a sound.
  In Jinx the menu's background is 21, which is `Mummy.MMP` (ID 0) member
  21, `BKGD_MainMenu.PICT`. `theScrappyNoScoobySnackSoundPool` holds
  `0x271001DE`, which is `HD.MMA` (ID `0x2710`) member 478,
  `50_6_01_1_SC.aif`. This settles
  [mmfw-container](../formats/mmfw-container.md)'s hypothesis about the ID:
  it picks the archive, but as the high half, not as a base to add to.

`theMainMenuScene` (type `MainMenuScene`, 20 bytes), side by side:

| Field | Jinx | Activity Challenge |
|---|---|---|
| background picture | 21, `BKGD_MainMenu.PICT` | 309, `BKGD_MainMenu.PICT` |
| music | −1, none | 316, `CampFireMusic.aif` |
| sound | 498, `MainMenu_NewMystery.AIF` | 222, `MainMenu_NewGame.AIF` |
| sound | 499, `MainMenu_Sound.AIF` | 192, `MainMenu_Sound.AIF` |
| buttons | object 1423, `theMainMenuButtons` (4 × `ThreeStateButton`, 26 bytes each, three picture numbers each: `MMquit_0001` to `_0003`, …) | object 327, `theMainMenuButtons` |

So **Jinx's menu has no music of its own**, and Jinx's code doesn't read the
field. `Title_Screen_Music.AIF` belongs
to the title screen: step 2 of `theTitleScene` names it (1,155 in Jinx, 321
in Activity Challenge).

### Animations

`Animation` records are 10 bytes, a u16 code and four more u16s. Codes 0–3
and 5–11 are used, the same set in all three titles. They read like steps:
show a picture at a place, wait, play a sound. They are what
`MMScriptedAnimationContext` runs. Mapping them is a packet of its own.

## Scope

### In scope

**A. The format (docs repo).**

1. `docs/formats/mmfw-scripts.md`, a new page: the block, the members, the
   references and the field maps of D2's types, each field with its evidence
   level and its code address. Hex citations come from at least two
   archives. `mmfw-container.md` links to it, and its type-block row,
   hypothesis and "Unknowns" are updated.
2. `tools/Get-MmfwScript.ps1` (PowerShell 7). It reads the block, checks
   that every member is its count times its record size plus the allowed
   strings, and writes a CSV: index, name, type, records, bytes, strings and
   an MD5 of the member. For D2's types it also resolves each reference and
   checks that it lands: an object of the expected type, or a member of an
   archive on hand. `-Name <object>` prints one object's fields.
3. The probe is run over all three scripts archives.

**B. The engine (fork, `engines/terraglyph/` only).**

4. **An `MmfwScripts` class** over `MmfwArchive`, as `MmfwPictures` and
   `MmfwSounds` are. It reads the block with every count, offset and length
   checked against the block, and gives each object's type, records and
   bytes by index or by name.
5. **D2's types as structs**, read field by field from the little-endian
   records, with references resolved to an object or to an archive and
   member.
6. **Checks.** At `resource` level 3, one line for each object in the
   probe's form, and a `script check: <n> objects, <m> failed` line.
7. **Console:** `mms_list [type]` and `mms_info <object>`, which shows a
   D2 type's fields with references named, and any other type's records as
   raw words.
8. **The launch, per D1.** The main menu is built from
   `theMummyApplication` (offset `0x88`) → `theMainMenuScene`, so the code
   holds no picture name: the background at (0, 0), then each button's
   picture at rest at its (x, y). The self-test builds the same scene
   off-screen and logs its MD5 before `self-test done`. The scripts archive
   is opened in a step of its own, so the existing archive lines don't
   change.

### Out of scope

- The animation steps and running them. The title screen's Scooby and the
  menu's idle animations wait for that packet.
- Input: hovering and clicking the menu's buttons, and going from scene to
  scene.
- The field maps of the other types (rooms, puzzles, dialogue, logic
  statements), unless D2 says otherwise.
- Writing the file back.
- Films (`.MMF`) and the splash screen's AVIs.
- Any change to Gen 1 code paths.

## Decisions

Decided by Jeff on 2026-12-11 ("Yes, as recommended"), and logged in
[DECISIONS.md](../ai/DECISIONS.md).

- **D1. What a Jinx launch shows: (a), the main menu.** It is built as
  `theMainMenuScene` describes it, reached from `theMummyApplication`: the
  background and the four buttons in their resting state, and silence,
  because its music slot is empty. No input yet. It is the first screen
  built from the game's own data, and the code loses its last resource name.
  *Not taken:* (b) the title screen as a still picture with
  `Title_Screen_Music.AIF`, then the menu; (c) no change.
- **D2. Field maps: (a), five types.** `MummyApplication` (the root),
  `MainMenuScene`, `ThreeStateButton`, `Picture` and `Sound`, each traced in
  the code. Every object of every type is still read and size-checked, and
  the console shows the rest as raw words. Each later packet maps the types
  it needs. *Not taken:* (b) all 99 types Jinx uses.
- **D3. Titles: (a), Jinx in the engine.** Activity Challenge and
  *Case File #1* go through the probe only, as in WP-149 and WP-150. *Not
  taken:* (b) also launching Activity Challenge.

## Dependencies

- Jinx's data and `Scooby.exe` in `tools/exes/jinx/`, and the scripts
  archives in `tools/exes/activity/` and `tools/exes/casefile1/`
  (gitignored, all on hand).
- Ghidra (headless), for the field maps.
- A fork worktree from `tools/New-ForkWorktree.ps1`, based on `e258c1f81f`
  or later, and the MSYS2 UCRT64 toolchain.
- The self-hosted runner, for the gate.
- About 1 GB free on C: for the worktree and its build. C: briefly hit 0 on
  2026-12-11 from other sessions' builds; the pre-flight found 22 GB.

## Exit criteria

1. `mmfw-scripts.md` documents the block, the members, the references and
   D2's types, with hex citations from at least two archives and the Ghidra
   address for every field marked Observed (code).
2. `Get-MmfwScript.ps1` reads all three archives with 0 failures: 1,666,
   380 and 1,195 objects, every member's size accounted for. It is shown to
   fail on a corrupted copy.
3. Every reference in D2's types, in all three titles, lands on an object of
   the expected type or a member of an archive on hand.
4. The engine's line for each of Jinx's 1,666 objects equals the probe's.
5. Malformed scripts are rejected with a warning that names the fault, and
   the engine doesn't crash. Five cases, each in a scratch copy of
   `Mummy.mms`, changed only past byte 5,000, which is as far as detection
   hashes: a version other than 12, a type count that runs past the block,
   an object whose type is past the type count, a member whose size doesn't
   fit its records, and a reference past the last object.
6. `mms_list` and `mms_info` run from the console in Jinx. D1's launch is
   met, and Jeff says whether the screen looks right.
7. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing.
8. TerraGlyph-only build: 0 errors and 0 warnings in `engines/terraglyph/`.
   The fork diff stays inside `engines/terraglyph/`.
9. The fork PR's `terraglyph-selftest` check is green for all three titles.
   Gen 1 is unchanged. Jinx only gains lines: the script check, its object
   lines and the menu's line. No accept run is expected. If a baseline line
   changes anyway, it is shown, and Jeff accepts it with an accept run.

## Deliverables

- Fork PR on `scooby-engine`: `MmfwScripts`, D2's types, the checks, the
  console commands and D1's launch.
- Docs PR: `mmfw-scripts.md`, the `mmfw-container.md` updates,
  `tools/Get-MmfwScript.ps1`, this WP's Result, WORK_INDEX and EC-025.
- The CSVs stay local, and the format doc quotes the counts.

## Notes

- **Generation discipline.** The block's layout is Gen 2 (code and files)
  and Gen 3 (files). *Case File #1*'s types differ (`SM…` scenes), so its
  field maps aren't assumed from Jinx's.
- **Copyright posture.** No member is copied into either repo. The docs
  carry layouts, counts, type names and the few object names needed to
  explain them.
- **Detection.** It hashes the first 5,000 bytes of `Mummy.mms`, which
  holds the offset table but not the block (`0x1A30` on), hence criterion
  5's rule.
- **Time in the gate.** Reading 887 KB of objects adds little. The execution
  records it.
- **Hand-off.** The animation steps are the likely next Gen 2 packet. They
  bring the title screen and the menu to life, and every room uses them.

## Result

Executed 2026-12-11 per [EC-025](../execution-checklists/EC-025-mmfw-scripts.md),
whose step outcomes carry the full evidence. All nine criteria are met and
both PRs are merged.

**PRs**
- Fork [barefootbetters/scummvm#131](https://github.com/barefootbetters/scummvm/pull/131),
  merged as `666aefa538`: `MmfwScripts`, D2's types, the checks, the console
  commands and D1's launch.
- Docs [barefootbetters/terraglyph-engine#423](https://github.com/barefootbetters/terraglyph-engine/pull/423),
  merged as `cd23d1e`: the format pages, the probe, Integration, the
  self-test page and this Result.

**Deviation from the scope lock.** `engines/terraglyph/mmfw_archive.{h,cpp}`
changed too. `MmfwArchive` refused every `II` archive since WP-148. It now
accepts `II` for the tag `Scripts` only, and names the members `#0000` on,
as the archive has no names. *Jinx*'s other archives log as before: the
gate's baseline lines for them are unchanged.

| # | Criterion | Met | Evidence |
|---|---|---|---|
| 1 | Format page, hex citations from two archives, an address for each field from code | ✅ | [mmfw-scripts](../formats/mmfw-scripts.md), cited from `Mummy.mms`, `Bonus.mms` and `Museum.MMS`. |
| 2 | Probe reads all three archives with 0 failures, and fails on a corrupted copy | ✅ | 1,666, 380 and 1,195 objects, every member's size accounted for, exit 0. Exit 1 on each of the five damaged copies, each fault named. |
| 3 | Every reference in D2's types lands | ✅ | Jinx 334 landed, 25 none; Activity Challenge 240, 1; *Case File #1* 86, 0. 0 failed in each. |
| 4 | The engine's 1,666 lines equal the probe's | ✅ | All equal. The compare was shown to fail on an edited log first. |
| 5 | Five malformed cases rejected with a named warning, no crash | ✅ | Each run logs its fault, `scripts not open` and `menu built: FAIL`, and reaches `self-test done` with exit 0. The warnings are in EC-025 Step 2. `mmfw_script.cpp` also ran under ASan and UBSan (below). |
| 6 | `mms_list` and `mms_info` in Jinx; D1's launch; Jeff looks | ✅ | Jeff ran `mms_info theMainMenuScene`, `mms_list ThreeStateButton` (19 objects) and `mms_info theMainMenuButtons` in Jinx, 2026-12-11. The fields equal the probe's. Jeff on the launch: "yes the Jinx's main menu looks correct, just missing the mouse cursor". The cursor is a follow-up (below). |
| 7 | No direct file API | ✅ | The grep finds nothing. |
| 8 | 0 errors and 0 warnings in `engines/terraglyph/`; diff inside it | ✅ | Build exit 0, no warning. The 9 files changed are all in that folder. |
| 9 | Fork check green; Gen 1 unchanged; Jinx only gains lines | ✅ | [run 48887576145](https://github.com/barefootbetters/scummvm/actions/runs/48887576145) on `1cc12dd0b3`, base `e258c1f81f`: *Showdown*, *Phantom* and *Jinx* PASS, no accept run. The same gate run locally against that baseline, `-GameRoot C:\terraglyph-ci\games`: *Showdown* and *Phantom* 0 changed, 0 added; *Jinx* 0 removed or changed, 6,684 added. |

*Jinx*'s self-test takes 21 s on this machine, up from 19 s.

**The menu's MD5.** The composed menu's MD5 equals `BKGD_MainMenu.PICT`'s,
because each button's picture at rest equals the background under it, pixel
for pixel (checked for all four). Drawing the second state instead changed
the MD5, so the buttons are drawn. They first show when a packet adds hover.

**The mouse cursor.** No Gen 2 launch shows a pointer, since WP-149: the
Gen 2 code gives ScummVM no cursor. *Jinx*'s own are in the scripts,
`theMummyApplication` `0xBC` → `theGameCursors`, a `CursorSet` of 61
references to `Cursor` objects (`arrowCursor`, …, 20 bytes each), which D2
doesn't map. They belong with the packet that adds input and hover.

**ASan and UBSan.** `mmfw_script.cpp`, unchanged, built with both in WSL
(`g++` 15.2, `-fno-sanitize-recover=all`) and run over 90,000 damaged copies
of the three archives (one to four edits each, in the block or the members):
65,970 opened and every accessor was exercised, 24,030 were refused. No
finding, exit 0.
