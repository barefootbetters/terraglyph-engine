---
layout: default
title: "WP-132: Game thumbnails in the TV app's grid"
---

# WP-132: Game thumbnails in the TV app's grid

**Status:** 📝 Drafted (2026-11-30). Decisions D1–D3 are open for Jeff
([§Decisions](#decisions-for-jeff)).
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
shared GUI code (`common/zip-set.cpp`, outside `engines/terraglyph/`), and
the packet changes what the TV build packages.
**Targets generation(s):** none. The grid and the icon packs are
engine-independent; the first two thumbnails are for Gen 1 titles
(*Showdown* and *Phantom*), and no engine code changes.
**Estimated effort:** 1 day for the mechanism, the pack script and the TV
check. The art itself is separate (D3).

---

## Goal

Each TerraGlyph game in the TV app's grid shows its own thumbnail instead of
the grey tile with its name. The thumbnails are built from hand-made SVG
masters into a pack that ships with the private identity, never in the fork.
A plain ScummVM build is unchanged.

## Background

**How the grid finds a thumbnail** (`gui/widgets/grid.cpp`,
`GridWidget::reloadThumbnails()` on the fork's `scooby-engine`):
- It looks up `icons/<engineid>-<gameid>.png` in the GUI's icons set, then
  `icons/<engineid>.png`. For the TerraGlyph games these are
  `icons/terraglyph-showdown.png`, `icons/terraglyph-phantomknight.png` and
  the fallback `icons/terraglyph.png`.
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
  `assets` folder extracted from the APK).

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
1920×1080 GUI at `gui_scale=140`, the TV theme). A 512×512 RGBA test card
was placed by hand as a pack in the app's `icons` folder and shown as
*Showdown*'s thumbnail. Captures stay local, as they show the app's name.
Afterwards `scummvm.ini` was restored byte-identical and the pack removed.

| Icons per row | Image drawn | From a 512 source |
|---|---|---|
| 4 (default) | 256 × 256 px | halved, clean |
| 3 | 380 px wide | reduced, clean |
| 2 | 627 px wide | enlarged and soft; the tile is taller than the grid |

The language flag covers about the right 25% and top 13% of the image, and
the platform logo about a 17% square bottom-right. A 20 px line of text in the
source drew at 10 px at 4 per row.

## Scope

### In scope

1. **The thumbnail specification**, recorded in the private identity
   README: 512 × 512 px, RGB or RGBA PNG (no palette), square composition,
   nothing essential in the flag corner (top-right, 25% × 13%) or the
   platform corner (bottom-right, 17% square), and any lettering at least
   56 px tall in the source.
2. **SVG masters** in the private identity, one per game D2 names, made by
   hand (D3 decides what they show).
3. **A pack script**, `New-ThumbnailPack.ps1` in the private identity's
   `tools/`, in PowerShell 7. It exports each master to a 512 × 512 PNG with
   Inkscape's CLI, checks the size and the PNG colour type (2 or 6), and
   writes the zip `assets/gui-icons-tvapp.dat` with the entries at
   `icons/terraglyph-<gameid>.png`. It is re-runnable, and the same masters
   give the same pack.
4. **The fork mechanism**, as D1 decides. With (a): `generateZipSet()` also
   adds the `gui-icons*.dat` packs `SearchMan` holds (so an APK's asset-root
   pack loads), after the `iconspath` packs and before the default file,
   never the default file twice. One brand-free `GUI:` or `COMMON:` commit,
   written upstream-ready.
5. **The TV build**: FreeType and the private identity, versionCode above
   the TV's current one, `adb install -r` only.
6. **Plain build unchanged**: with the identity unset, no pack in the APK,
   and the grid as before.

### Out of scope

- **The art's final look and any licensed artwork:** D3; the packet ships
  whatever masters D3 settles, placeholders if need be.
- **Thumbnails for games the app doesn't ship yet** (*Jinx at the Sphinx*
  and later): one master each when they're added, through the same script.
- **Beneath a Steel Sky:** the stock `gui-icons.dat` already has its icon.
- **A Google Play feature graphic and store screenshots:**
  [WP-084](WP-084-google-tv-first-release.md).
- **The grid's layout at 2 per row** (the tile taller than the grid): a
  theme follow-up if Jeff wants that setting.

## Decisions for Jeff

| # | Decision | Options | Recommendation |
|---|---|---|---|
| D1 | How the pack reaches the grid | (a) ship `gui-icons-tvapp.dat` at the APK's asset root and let `generateZipSet()` also load packs from `SearchMan` (one fork commit); (b) replace `gui-icons.dat` by name with a merged copy, and override `MD5SUMS` too so updates extract it (no fork commit); (c) have the Android activity copy asset-root packs into `iconspath` at start (Java) | **(a).** It reads the pack in place as the theme and `tvapp.ini` are read, so no extraction step can go stale. A plain build has no such pack and behaves as before. (b) has to rebuild a merged file and `MD5SUMS` on every fork update. (c) duplicates the file and adds Java for the same result. |
| D2 | Which thumbnails ship | (a) *Showdown* and *Phantom*, plus the `terraglyph.png` fallback; (b) the two games only | **(a).** The fallback covers any TerraGlyph game added before its own art exists, instead of a grey tile. |
| D3 | What the thumbnails show | (a) studio-made title cards: the game's name lettered in the TV theme's fonts and palette, with a simple drawn motif; (b) the games' own box or disc art, redrawn as SVG | Jeff's call. (a) needs nothing from outside the studio. (b) is the more recognisable face for the games, and depends on what the licence deal covers. |

## Dependencies

- The fork's `scooby-engine` tip, in a fork worktree from
  `tools/New-ForkWorktree.ps1` (never in `C:\dev\scummvm`).
- The private identity repository (`scooby-engine-private`), in its own
  worktree.
- Inkscape 1.x on Windows (`C:\Program Files\Inkscape\bin\inkscape.com`).
- The Android build in WSL with FreeType 2.13.3 for armeabi-v7a
  (`/opt/build/ft-v7a`), as WP-104 built it.
- The TCL 65Q77K on Windows `adb`, by its current serial (the mDNS name
  `adb devices` lists; the IP port changes).

## Execution

1. Pre-flight: confirm the `SearchMan` route on the device. A pack at the
   APK's asset root is listed by `SearchMan.listMatchingMembers()`, and the
   loading order puts it above the default `gui-icons.dat`. Record the TV's
   versionCode.
2. The fork commit (D1), tested on Windows first. With a pack on
   `SearchMan`'s path the thumbnail shows; with none, the debug log shows
   the same packs as before.
3. The masters and `New-ThumbnailPack.ps1`; run it and check the pack's
   entries and PNG colour types.
4. The TV build and install; captures at 4 and 3 per row; the list view
   unchanged.
5. A downloaded icon pack: if the app offers the download, check
   TerraGlyph's thumbnails still show with it in `iconspath`.
6. The plain build check.
7. Fork PR, private PR, docs close.

## Exit criteria

1. [ ] D1–D3 answered and recorded in `docs/ai/DECISIONS.md`.
2. [ ] On the TCL, each game D2 names shows its own thumbnail in the grid at
       4 and at 3 per row (captures, kept local), drawn at the measured size
       (256 px at 4 per row), with no art lost under the flag or platform
       icon.
3. [ ] The pack is rebuilt from the masters by `New-ThumbnailPack.ps1` alone,
       and two runs give byte-identical PNGs.
4. [ ] An update install (`adb install -r` over the previous build, no data
       cleared) shows the new thumbnails without a reinstall. This is the
       `MD5SUMS` failure D1 avoids.
5. [ ] With the identity unset, the APK has no `gui-icons-tvapp.dat` and the
       grid's tiles are unchanged (capture or debug log).
6. [ ] The fork commit is brand-free: `git log -p` over it grepped for the
       app's name, its distinctive word and the package id, with no hits
       beyond the author line.
7. [ ] The build has no new warnings in the changed file under clang
       (Android) and GCC (Windows).

## Deliverables

- Fork: one commit on a `wp-132-*` branch, PR into `scooby-engine` (D1 (a)
  or (c)); none for (b).
- Private: the masters, `tools/New-ThumbnailPack.ps1`, the built
  `assets/gui-icons-tvapp.dat`, and the README's specification. One PR.
- Public docs: this WP's §Result, EC-019, the WORK_INDEX row, and D1–D3 in
  `docs/ai/DECISIONS.md`.
- Not committed: device captures (they show the app's name), APKs.

## Notes

- With D1 (a) the order among packs shouldn't matter: no upstream pack
  carries `terraglyph` icons, so the lookup falls through to the pack that
  has them. The pre-flight confirms this rather than assuming it.
- The TV app's identity assets already include the theme as a zip read in
  place; the pack follows the same pattern, which is D1 (a)'s case.
- Art is made by hand in SVG, never with an image generator.
