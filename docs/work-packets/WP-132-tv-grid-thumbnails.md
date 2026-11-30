---
layout: default
title: "WP-132: Game thumbnails in the TV app's grid"
---

# WP-132: Game thumbnails in the TV app's grid

**Status:** 📝 Drafted (2026-11-30). Decisions D1–D4 answered by Jeff on
2026-11-30: D3 by supplying the games' box-front covers, D1, D2 and D4 all
as recommended ([§Decisions](#decisions-for-jeff),
[DECISIONS.md](../ai/DECISIONS.md#2026-11-30--wp-132-decisions-game-thumbnails-in-the-tv-apps-grid));
ready for pre-flight.
**Phase:** 5 (polish & distribution).
**Depends on:**
- [WP-104](WP-104-tv-reskin-theme-branding.md) (🚧): the private identity
  injection (`tvAppAssetsDir`) the thumbnails ship through. Its open criteria
  (Help and a controller, licenses, splash) don't touch this packet.
- [WP-118](WP-118-tv-dpad-gui-focus.md) ✅: the grid is the TV default again,
  so the thumbnails are the first thing a player sees.

**Unblocks:** a launcher whose games are recognisable at 3 m, ahead of the
first store release ([WP-084](WP-084-google-tv-first-release.md)).
**Companion EC:** [EC-019](../execution-checklists/EC-019-tv-grid-thumbnails.md).
**Pre-flight:** required. D1's recommendation adds a commit to the fork's
shared code (`common/zip-set.cpp`, outside `engines/terraglyph/`), and
the packet changes what the TV build packages.
**Targets generation(s):** none. The grid and the icon packs are
engine-independent. The covers are for Gen 1 titles (*Showdown*, *Phantom*)
and detected Gen 2/3 titles (D2), and no engine code changes.
**Estimated effort:** 1 day for the mechanism, the pack script and the TV
check.

---

## Goal

Each TerraGlyph game in the TV app's grid shows its own box-front cover
instead of the grey tile with its name. The covers ship as an icon pack in
the private identity, never in the fork. A plain ScummVM build is unchanged.

## Background

**How the grid finds a thumbnail** (`gui/widgets/grid.cpp`,
`GridWidget::reloadThumbnails()` on the fork's `scooby-engine`):
- It looks up `icons/<engineid>-<gameid>.png` in the GUI's icons set, then
  `icons/<engineid>.png`. For TerraGlyph games that is
  `icons/terraglyph-<gameid>.png`, with `icons/terraglyph.png` as the
  fallback.
- Thumbnails are PNG only (`loadSurfaceFromFile()`); SVG is read only for the
  grid's extra icons. A PNG that decodes to 8-bit (a palette PNG) is
  dropped, and the tile stays grey.
- The image is scaled to fit the square tile, keeping its proportions
  (`scaleGfx()`, filtered). A portrait image gets bars at its sides.

**Where the icons set comes from** (`GuiManager::initIconsSet()` and
`Common::generateZipSet()`):
- Every `gui-icons*.dat` zip in `iconspath`, sorted by name, newest-named
  first. On Android `iconspath` is `<app files>/icons`, empty unless the
  player downloads an icon pack.
- Then the default `gui-icons.dat`, from `themepath` (on Android the
  `assets` folder extracted from the APK). The stock file has 99 icons,
  `sky-sky.png` among them, and none for TerraGlyph.

**Why the TV app can't just ship a file today:**
- The identity's assets (`tvAppAssetsDir`) are packaged at the APK's asset
  root, next to `tvapp.ini` and the `tvapp.zip` theme. They are read in place
  through the Android asset archive in `SearchMan`, never extracted. The
  pack loader scans only `iconspath`, so a `gui-icons-*.dat` there is never
  seen.
- Replacing `assets/gui-icons.dat` by name would reach the APK, but the
  copy in the app's files is refreshed only when the APK's `MD5SUMS`
  changes. `android.mk` builds `MD5SUMS` from the fork's own dist files,
  not the identity's. An update that changes only the thumbnails would
  never be extracted on a TV that already has the app.

**Measured on the TCL 65Q77K** (2026-11-30, versionCode 26041041, the TV's
1920×1080 GUI at `gui_scale=140`, the TV theme). Packs were placed by hand
in the app's `icons` folder. Captures stay local, as they show the app's
name.
- A 512×512 RGBA test card, as *Showdown*'s thumbnail, drew at these sizes.
  Afterwards `scummvm.ini` was restored byte-identical and the pack
  removed.

  | Icons per row | Image drawn | From a 512 source |
  |---|---|---|
  | 4 (default) | 256 × 256 px | halved, clean |
  | 3 | 380 px wide | reduced, clean |
  | 2 | 627 px wide | enlarged and soft; the tile is taller than the grid |

- The language flag covers about the right 25% and top 13% of the image,
  and the platform logo about a 17% square bottom-right. A 20 px line of
  text in the source drew at 10 px at 4 per row.
- **Jeff's covers** (`gui-icons-preview.dat`, the four TerraGlyph covers,
  bytes unchanged) at 4 per row: *Showdown* and *Phantom* show their covers,
  recognisable, and the titles are readable on the tiles. The flag sits over
  the end of each cover's "Scooby-Doo!" logo. *Phantom*'s cover is the
  German edition, so its tile reads "Entführung im Spukschloss" (D4).
  `scummvm.ini` was unchanged. **This preview pack was left on the TV** for
  Jeff to see; the pre-flight removes it before testing.

**The covers** (Jeff, 2026-11-30; kept with the private material, with an
`artwork-manifest.json` that records each one's source edition): 512 × 512,
PNG colour type 2 (RGB), 8-bit. They meet the specification as supplied.
Seven are Scooby-Doo titles and two are Humongous titles. In the fork's
detection table these four have a TerraGlyph game id:

| `gameid` | Cover |
|---|---|
| `showdown` | *Showdown in Ghost Town*, retail box front |
| `phantomknight` | *Phantom of the Knight*, German retail box front (D4) |
| `jinxsphinx` | *Jinx at the Sphinx*, retail box front |
| `casefile1` | *Case File #1: The Glowing Bug Man*, retail box front |

`activitychallenge` has no cover. *Case File #2* and *#3*, *Classic Creep
Capers* (an N64 title) and the two Humongous games have no TerraGlyph game
id.

## Scope

### In scope

1. **The thumbnail specification**, recorded in the private identity
   README: 512 × 512 px, RGB or RGBA PNG (no palette), square, nothing
   essential in the flag corner (top-right, 25% × 13%) or the platform corner
   (bottom-right, 17% square), and any lettering at least 56 px tall in the
   source.
2. **The covers** for the game ids D2 names, copied into the private identity
   (`thumbnails/`, with the manifest) byte for byte, never re-encoded.
3. **A pack script**, `New-ThumbnailPack.ps1` in the private identity's
   `tools/`, in PowerShell 7:
   - it reads a map from `gameid` to cover file;
   - it checks each cover's size and PNG colour type (2 or 6);
   - it writes the zip `assets/gui-icons-tvapp.dat` with entries at
     `icons/terraglyph-<gameid>.png`;
   - it is re-runnable, and the same covers give entries byte-identical to
     the covers.
4. **The fork mechanism**, as D1 decides. With (a), `generateZipSet()` also
   adds the `gui-icons*.dat` packs `SearchMan` holds, so an APK's asset-root
   pack loads:
   - after the `iconspath` packs and before the default file;
   - never the default file twice.

   One brand-free commit, written upstream-ready.
5. **The TV build**: FreeType and the private identity, versionCode above
   the TV's current one, `adb install -r` only.
6. **Plain build unchanged**: with the identity unset, no pack in the APK,
   and the grid as before.

### Out of scope

- **Covers for games with no TerraGlyph game id** (*Case File #2* and *#3*,
  *Classic Creep Capers*): when the fork detects them, one map line each.
- **The Humongous covers:** those are SCUMM-engine games, and the TV build
  has only the `terraglyph` and `sky` engines. They belong in a packet that
  adds the SCUMM engine to the TV build.
- **Beneath a Steel Sky:** the stock `gui-icons.dat` already has its icon.
- **A Google Play feature graphic and store screenshots:**
  [WP-084](WP-084-google-tv-first-release.md).
- **The grid's layout at 2 per row** (the tile taller than the grid): a
  theme follow-up if Jeff wants that setting.

## Decisions for Jeff

Jeff, 2026-11-30: D3 answered by supplying the covers; D1, D2 and D4: "Yes,
all three". Every recommendation below is the decision.

| # | Decision | Options | Recommendation (approved) |
|---|---|---|---|
| D1 | How the pack reaches the grid | (a) ship `gui-icons-tvapp.dat` at the APK's asset root and let `generateZipSet()` also load packs from `SearchMan` (one fork commit); (b) replace `gui-icons.dat` by name with a merged copy, and override `MD5SUMS` too so updates extract it (no fork commit); (c) have the Android activity copy asset-root packs into `iconspath` at start (Java) | **(a).** It reads the pack in place, as the theme and `tvapp.ini` are read, so no extraction step can go stale. A plain build has no such pack and behaves as before. (b) has to rebuild a merged file and `MD5SUMS` on every fork update. (c) duplicates the file and adds Java for the same result. |
| D2 | Which covers ship | (a) every detected TerraGlyph game with a cover: `showdown`, `phantomknight`, `jinxsphinx`, `casefile1`; (b) only the two the app plays today | **(a).** About 1.9 MB, and a game shows its cover the day the app adds it. No `terraglyph.png` fallback until there's art for one, so `activitychallenge` keeps the grey tile. |
| D3 | What the thumbnails show | (a) studio-made title cards; (b) the games' own box art | **Answered (b)** by Jeff, 2026-11-30: he supplied the box-front covers. |
| D4 | *Phantom*'s cover is the German edition | (a) find the English retail front and use it; (b) ship the German one | **(a).** The app is English, and the tile reads "Entführung im Spukschloss" under the logo. (b) ships now if an English scan isn't to hand. |

## Dependencies

- The fork's `scooby-engine` tip, in a fork worktree from
  `tools/New-ForkWorktree.ps1` (never in `C:\dev\scummvm`).
- The private identity repository (`scooby-engine-private`), in its own
  worktree.
- Jeff's covers and manifest (`C:\pcloud\scooby-engine\ImagesGameThumbnails\game-thumbnails`).
- The Android build in WSL with FreeType 2.13.3 for armeabi-v7a
  (`/opt/build/ft-v7a`), as WP-104 built it.
- The TCL 65Q77K on Windows `adb`, by its current serial (the mDNS name
  `adb devices` lists; the IP port changes).

## Execution

1. **Pre-flight.**
   - Remove the preview pack from the TV (`files/icons/gui-icons-preview.dat`).
   - Confirm the `SearchMan` route on the device: a pack at the APK's asset
     root is listed by `SearchMan.listMatchingMembers()`, and the loading
     order puts it above the default `gui-icons.dat`.
   - Record the TV's versionCode.
2. **The fork commit** (D1), tested on Windows first. With a pack on
   `SearchMan`'s path, the thumbnail shows; with none, the debug log shows
   the same packs as before.
3. **The covers and `New-ThumbnailPack.ps1`.** Run the script, then check the
   pack's entries against the covers byte for byte.
4. **The TV build and install.** Captures at 4 and 3 per row, and the list
   view unchanged.
5. **A downloaded icon pack.** If the app offers the download, check
   TerraGlyph's covers still show with it in `iconspath`.
6. **The plain build check.**
7. **Close:** fork PR, private PR, docs.

## Exit criteria

1. [x] D1–D4 answered and recorded in `docs/ai/DECISIONS.md` (2026-11-30).
2. [ ] *Phantom*'s English retail front in the pack (D4), or, if none is to
       hand, the German cover with that noted in §Result.
3. [ ] On the TCL, each game the app has from D2's list shows its cover in
       the grid, at 4 and at 3 per row (captures, kept local). It is drawn
       at the measured size, 256 px at 4 per row.
4. [ ] The pack is rebuilt by `New-ThumbnailPack.ps1` alone, and its entries
       are byte-identical to the covers.
5. [ ] An update install (`adb install -r` over the previous build, no data
       cleared) shows the covers without a reinstall, with no hand-placed
       pack in `iconspath`. This is the `MD5SUMS` failure D1 avoids.
6. [ ] With the identity unset, the APK has no `gui-icons-tvapp.dat` and the
       grid's tiles are unchanged (capture or debug log).
7. [ ] The fork commit is brand-free: `git log -p` over it grepped for the
       app's name, its distinctive word and the package id, with no hits
       beyond the author line.
8. [ ] The build has no new warnings in the changed file under clang
       (Android) and GCC (Windows).

## Deliverables

- **Fork:** one commit on a `wp-132-*` branch, PR into `scooby-engine` (D1 (a)
  or (c)); none for (b).
- **Private:** one PR with
  - the covers and their manifest;
  - `tools/New-ThumbnailPack.ps1` and its `gameid` map;
  - the built `assets/gui-icons-tvapp.dat`;
  - the README's specification.
- **Public docs:** this WP's §Result, EC-019, the WORK_INDEX row, and D1–D4
  in `docs/ai/DECISIONS.md`.
- **Not committed:** device captures (they show the app's name) and APKs.

## Notes

- With D1 (a) the order among packs shouldn't matter. No upstream pack
  carries `terraglyph` icons, so the lookup falls through to the pack that
  has them. The pre-flight confirms this rather than assuming it.
- The TV app's identity assets already include the theme as a zip read in
  place; the pack follows the same pattern, which is D1 (a)'s case.
- The covers are third-party retail artwork and stay in the private
  repository with the rest of the identity. The public fork carries only the
  loading mechanism.
