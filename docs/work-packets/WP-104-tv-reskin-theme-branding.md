---
layout: default
title: "WP-104: TV app theme and branding"
---

# WP-104: TV app theme and branding — the studio's own look on the ScummVM GUI

**Status:** 📝 Drafted (2026-11-28). Research done in the drafting session
(the fork read at `scooby-engine` `1604799960`; Google's TV and Play pages
and ScummVM's policies checked 2026-11-28). The requirements, asset list and
art brief are kept privately, because they carry the product name
([2026-11-26 naming decision](../ai/DECISIONS.md#2026-11-26--public-naming-the-packaged-edition-targets-google-tv)).
**Phase:** 5 (polish and distribution).
**Depends on:** [WP-085](WP-085-tv-app-pipeline.md) (the app shell and its
build-time identity: fork commit `99d611a9d8`); D1, the final app name
(answered 2026-11-28, tracked privately).
**Unblocks:** the Play release's art and listing
([WP-084](WP-084-google-tv-first-release.md) scope 10); the remote-first
focus work (follow-up packet, see §Out of scope).
**Companion EC:** EC-015, drafted with the pre-flight.
**Pre-flight required:** **Yes.** It changes the fork outside
`engines/terraglyph/` (build configuration, Android resources, the GUI's
defaults and strings).
**Targets generation(s):** none. No engine code changes.
**Estimated effort:** about 3–4 days of fork and build work, plus the art.
The art is made outside this packet, from the private asset list.

---

## Goal

Give the TV app its own look and name on every screen a player sees, from the
TV home row to the in-game menu, without putting branded files in the public
fork. **Done means a sideloaded build on the TCL 65Q77K shows the studio's
icon, banner, splash, theme, fonts and wording, keeps ScummVM's attribution
and licenses in About, and builds plain ScummVM when the identity inputs are
absent.**

## Background

- **The pattern exists.** WP-085 injects the app's id, label, launcher icon
  and TV banner from Gradle properties (`tvAppId`, `tvAppLabel`,
  `tvAppResDir`; `dists/android/build.gradle:16-41`). The public fork keeps
  ScummVM's id, name and art as defaults (WP-085 pre-flight Q1). This packet
  extends the same idea to the GUI theme, the splash, colours and strings.
- **What a theme can change (no code):** the palette, every widget's look,
  layout sizes, the launcher and menu logos (`logo.bmp` / `logo_small.bmp`,
  which may point at SVGs), cursors, checkboxes and radios, small glyphs, and
  the GUI fonts. TTFs inside the theme zip are found before the shared fonts
  archive (`gui/ThemeEngine.cpp:1816-1845`).
  - Widgets are vector draw steps (`gui/ThemeParser.cpp:463-483`), so there
    are **no 9-slice frames**.
  - BMPs use `#FF00FF` as transparent, PNGs keep alpha, and SVGs are
    rasterised at the GUI scale (`ThemeEngine.cpp:639-716`).
- **What needs code:**
  - shipping a theme zip from outside the tree (`Makefile.common:403`,
    `backends/platform/android/android.mk:52-54`);
  - making it the default (`gui/gui-manager.cpp:88`);
  - the Android splash and colours (`res/drawable/splash.xml`,
    `res/values/colors.xml`). `tvAppResDir` can't override these, because it
    is a second `res.srcDirs` entry in the same source set;
  - "ScummVM" in UI strings (≥ 24 in `gui/`);
  - the About header (`gui/about.cpp:69-227`);
  - the window caption (`base/main.cpp:391`);
  - a heading font slot: the theme has five slots and none is a heading
    (`ThemeParser.cpp:39-43`).
- **TV gaps found** (need code, not art):
  - The grid launcher, the Android default since WP-085, has no key handling;
    only `ListWidget` takes the arrows (`gui/widgets/list.cpp:576`).
  - Dialog buttons can't take focus, and OK clicks at the pointer
    (`gui/gui-manager.cpp:164-167`, `backends/platform/android/android.cpp:759`).
  - There's no focus draw state.
  - These go to a follow-up packet; this packet only draws the focus look
    once it exists.
- **Licensing.** ScummVM is GPLv3+ with no §7 additional terms (`COPYING`).
  - A rebranded binary keeps the license notices, says it's modified (§5(a)),
    shows Appropriate Legal Notices in its UI (§5(d)), and offers the
    corresponding source (§6). The build-time identity inputs count as part
    of that source.
  - Raleway and Playfair Display are SIL OFL 1.1 and may be bundled with their
    license files.
- **AI art stays out of upstream.** ScummVM's `AI-GUIDELINES.md` (fork root,
  line 69) bars AI-made media assets such as logos and icons. Branded files
  never enter the fork here. The fork commits are brand-free mechanism, kept
  separate from engine commits and written by hand.

## Scope

### In scope

1. **Fork mechanism commits** (brand-free; branch `wp-104-tv-reskin` off a
   freshly fetched `origin/scooby-engine`):
   1. An extra-themes hook: a make variable that adds a theme zip from a path
      outside the tree to the shipped themes (Android assets; Windows and
      Linux when they come).
   2. A build-time default theme id (falls back to `scummremastered`).
   3. Android resource overlay: `tvAppResDir` moves from `main`'s
      `res.srcDirs` to an overlay source set, so a packaged build can
      override the splash logo, `colorPrimary` / `colorBackground` and
      strings by name (D4). The build has to prove this works.
   4. A TV default for `gui_scale`, if the device check (step 4) shows the
      default is too small at 3 m.
   5. About: an optional build-provided header block (name, version, studio,
      support and source links) above ScummVM's unchanged attribution.
   6. The player-facing strings on the TV path (launcher buttons, the in-game
      menu, the import errors) take the app name from the build. Developer and
      options text stay as is (D6).
2. **The theme**, built outside the fork from the private asset list:
   palette, draw steps, layout sizes for 3 m, logos (SVG), cursors, toggles,
   glyphs, Raleway in the four text slots with Noto kept for non-Latin
   languages. Theme id and name from the private record.
3. **Android identity art** in the private identity folder: adaptive and
   legacy icons, the TV banner in five densities (with the app name, TV-BN),
   the splash lockup and colours (after 1.3).
4. **Device check on the TCL 65Q77K**: `wm density` and `wm size` recorded;
   every screen (TV row, splash, empty library, add game, library,
   options, in-game menu, save/load, About, Help) captured and checked at
   about 3 m. Text legible, nothing cut off at the edges.
5. **Licenses:** About and the licenses screen keep ScummVM's copyright,
   credits, GPL text and source link; add the modification notice, the
   not-affiliated line and the OFL texts.
6. **ScummVM team questions** drafted for Jeff to send (name use, notice,
   credit wording, source format). Nothing is sent by this packet.

### Out of scope

- **D-pad focus navigation** (grid keys, button focus, focus state,
  something-focused-at-launch): a follow-up packet. Until it lands, the list
  view may be the safer TV default (D7).
- **Guided import and the empty-library welcome:** new flows; they build on
  WP-085's open import route.
- **The simplified options set** for families.
- **Play listing graphics and screenshots**: WP-084 scope 10, using this
  packet's art.
- **Windows and Raspberry Pi branding** (exe icon, version info, installer,
  desktop entry): later, unless D5 says otherwise.
- **Per-game cover tiles:** licensed game art, per title.
- **Any upstream PR.**

## Decisions for Jeff

| # | Decision | Recommendation |
|---|---|---|
| D1 | The final app name. It goes into the banner, logos and listing | **Answered 2026-11-28; tracked privately.** The package id is unchanged |
| D2 | Dark or light theme base | Dark (Google's TV guidance: light text on dark) |
| D3 | Where art masters and build files live | Masters in the studio's brand folder on pCloud; build-ready files beside WP-085's private identity record |
| D4 | Overlay source set for `tvAppResDir` (scope 1.3) vs. renaming resources in the fork | Overlay: smallest diff, overrides by name |
| D5 | Windows / Pi branding in this packet | No; TV first |
| D6 | How far to replace "ScummVM" in UI strings | The TV path only; attribution stays in About |
| D7 | TV default launcher view until focus navigation exists | List view on TV builds (arrows work in lists today); grid once the follow-up lands |

## Dependencies

- WP-085 🚧 for the shell: milestones 1, 3 and 4 are verified and merged
  (`0d5a69c769`). Its open import criterion doesn't block this packet.
- D1 ✅ (2026-11-28); D2–D7 before execution.
- The WP-085 build environment (WSL, NDK 23.2.8568313, libpng for the grid),
  per the [smart-TV guide](../reference/scummvm-smart-tv.md).
- The TCL 65Q77K over `adb`, the stock remote, and a Bluetooth controller.

## Execution

1. **Pre-flight** (`pre-flight-WP-104-<date>.md`) and EC-015; claim the number
   (no `WP-104` packet, branch or PR elsewhere).
2. **Mechanism commits** (scope 1), one per concern, each building plain
   ScummVM when its inputs are unset. Check: an empty-identity build is
   byte-identical in assets to today's, apart from expected build metadata.
3. **Theme** (scope 2): copy Remastered and the common layout, apply the
   palette and sizes, drop in the art, `scummtheme.py make`, load it with
   `--themepath` on Windows first, then on the TV.
4. **Device check** (scope 4): record density, size and safe area; tune
   layout sizes and `gui_scale`; capture every screen.
5. **Android art** (scope 3) into the identity folder; rebuild; confirm with
   `aapt2 dump badging` that the label, icon and banner resolve to the
   injected resources.
6. **Licenses and About** (scope 5); the outreach draft (scope 6).
7. **Result** here, with captures referenced from the run; fork PR into
   `scooby-engine`.

## Exit criteria

1. [ ] D1–D7 answered and recorded.
2. [ ] With the identity inputs unset, the fork builds plain ScummVM: id,
   name, icon, banner, splash, theme and About unchanged (checked, output
   recorded).
3. [ ] With them set, the TCL shows the studio's icon and banner in the TV
   home row, the branded splash colour and lockup, and the brand theme as the
   default on first run (captures).
4. [ ] Every screen in scope 4 is legible at about 3 m with the stock remote
   and a controller, and nothing is cut off at the edges (captures; Jeff's live
   check recorded as his).
5. [ ] The theme uses Raleway for Latin text and still renders a
   non-Latin GUI language correctly (one capture).
6. [ ] About shows the app's header **and** ScummVM's copyright, credits, GPL
   text, the modification notice and the source link.
7. [ ] The licenses screen lists GPLv3, ScummVM's `COPYING` / `COPYRIGHT` /
   `AUTHORS`, the OFL texts and the third-party notices.
8. [ ] No branded file (name, logo, icon, banner, theme) is in the fork; the
   fork's commits are brand-free and separate from engine commits
   (`git log` and a grep for the private name on the branch, recorded).
9. [ ] The ScummVM team questions are drafted for Jeff.

## Deliverables

- Fork branch and PR: the mechanism commits only.
- The theme folder and Android art, built from the private asset list (not in
  this repo).
- `pre-flight-WP-104-<date>.md`, EC-015, this packet's §Result.
- Never committed: the TV's captures that show its address or the app id.

## Notes

- **Evidence discipline.** Every device claim comes from a run that happened
  and was captured ([DECISIONS 2026-11-21](../ai/DECISIONS.md)).
- **Public/private boundary.** This packet names no product, price or launch
  date, and it doesn't link the private pages.
- **Fork maintenance.** Each mechanism commit should be small enough to
  offer upstream later. Anything offered upstream is rewritten by a human
  under ScummVM's AI guidelines, with no AI-made art.
- **Numbering.** Took 104 because WP-102 (the wizard's library) and WP-103
  (the maze centre) were taken while this was drafted (checked 2026-11-28: no
  `WP-104` packet on `main`, and no branch or PR here or in the fork).
