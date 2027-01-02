---
layout: default
title: "ScummVM Integration Contract"
---

# ScummVM Integration Contract

**Status:** Scaffold — sections populated as Phase 2 implementation lands
**ScummVM version pin:** `c553503d9d433726b22b43b3a6a0a86fd00125e9` (`scummvm/scummvm` `master`, 2026-11-13, "SCUMM: Hotspot highlighting with object names"). This is the base of the fork's `scooby-engine` branch ([barefootbetters/scummvm](https://github.com/barefootbetters/scummvm/tree/scooby-engine/engines/terraglyph)), pinned by [WP-010](work-packets/WP-010-scummvm-scaffold.md). Signatures below are checked against this commit.
**Engine location:** `engines/terraglyph/` (within the ScummVM fork)
**Vision doc reference:** [`docs/01-VISION.md`](01-VISION.md) — "Engine Contract (ScummVM Requirements)" section is the high-altitude principles; this doc owns the concrete API surface.

---

## What this doc is

The `terraglyph` engine must conform to ScummVM's engine architecture and
integration model — not as a general reimplementation, but as a
ScummVM-compatible engine module. This document enumerates the concrete
integration points: which classes to subclass, which APIs to call, which
files to ship, and what each Phase 2 work item has to satisfy before
upstream will accept the engine.

This doc has its own lifecycle: it tracks ScummVM upstream conventions
(which change between releases) separately from the vision doc (which
tracks the project's evolving understanding of the games themselves).
Pin a ScummVM commit hash in the header above before relying on any
specific signature called out below.

---

## Acceptance gates (TL;DR)

The following are the upstream-merge-blocking items. Phase 5 cannot ship
a PR unless every one of these is true:

1. Engine compiles cleanly against the pinned ScummVM commit.
2. Engine is registered via `MetaEngineDetection` and discovered by ScummVM's launcher.
3. Detection works on at least *Showdown* without false positives on unrelated game files.
4. All file I/O goes through `Common::File` / `Common::Archive` — no `fopen`, no `std::ifstream`, no raw POSIX/Win32 file calls.
5. All audio plays through `Audio::Mixer`; no direct DirectSound or platform audio calls.
6. Bink video plays through ScummVM's built-in `Video::BinkDecoder`; `binkw32.dll` is not loaded.
7. Engine is single-threaded; no `pthread`, no `std::thread`, no worker threads.
8. Code conforms to ScummVM's code style (see §11).
9. All source files carry the GPL-3.0 license header.
10. Engine is declared `ADGF_TESTING` (or higher) in detection.

---

## 1. Engine class

**Requirement:** Implement a subclass of `Engine` providing the main run loop.

**Upstream reference:** `engines/engine.h`, `engines/engine.cpp`. See ScummVM wiki [HOWTO-Add a new engine](https://wiki.scummvm.org/index.php?title=HOWTO-Add_a_new_engine).

**Acceptance criterion:** `TerraglyphEngine::run()` drives a cooperative event-pumping loop (calling `_system->getEventManager()->pollEvent()` each frame), returns `Common::kNoError` on clean exit, and contains no platform-specific surfaces or windowing calls. `syncSoundSettings()` is called once on startup (constructor or top of `run()`, per the engine's preference) before any audio plays, so the user's ScummVM volume preferences take effect on the first frame.

**Implementation notes:** WP-010 scaffold (2026-11-13): `TerraglyphEngine::run()` sets up 640 × 480 RGB565 with `initGraphics()`, returns `kUnsupportedColorMode` if the backend cannot provide it, calls `syncSoundSettings()`, then pumps events through a `Graphics::FrameLimiter` at 60 fps until `shouldQuit()`.

---

## 2. MetaEngine and detection

**Requirement:** Provide both a `MetaEngineDetection` subclass (for game discovery) and a `MetaEngine` subclass (for engine instantiation). These are deliberately split in current ScummVM.

**Upstream reference:** `engines/metaengine.h`, `engines/advancedDetector.h`. Recent example to copy structure from: [BOLT engine](https://wiki.scummvm.org/index.php/BOLT) and [beholdnec/scummvm-funhouse](https://github.com/beholdnec/scummvm-funhouse).

**Acceptance criterion:** The ScummVM launcher's "Add Game" dialog discovers a mounted *Showdown* disc without prompting the user to identify it manually.

**Implementation notes:** WP-010 and WP-012 (2026-11-14). `TerraglyphMetaEngineDetection` derives from `AdvancedMetaEngineDetection<Terraglyph::TerraglyphGameDescription>` and `TerraglyphMetaEngine` from `AdvancedMetaEngine<Terraglyph::TerraglyphGameDescription>`, so `createInstance()` receives the extended description (§3) and passes it to the engine. Detection was checked with `scummvm --detect --path=<disc root>` on each mounted ISO. That is the same advanced-detector code the "Add Game" dialog runs, but the dialog itself was not clicked through.

---

## 3. Game detection table (`ADGameDescription`)

**Requirement:** Define an extended `ADGameDescription` array (`AdvancedMetaEngineDetection` with a per-entry `gen` flag — see below). Signature files vary by engine generation per the Phase 1 Engine Lineage finding in [`docs/01-VISION.md`](01-VISION.md#engine-lineage-2026-06-finding):

| Generation | Titles | Signature files |
|---|---|---|
| Gen 1 | Showdown, Phantom | `Scooby.exe`, `TGIFILE.ART`, `object.ini` (all in `\scooby\`) |
| Gen 2 | Jinx | `Scooby.exe`, `Mummy.mms` (in `\Jinx\`), `Mummy.MMP` (disc root) |
| Gen 2 | Activity Challenge | `Bonus.mms`, `BONUS.MMP`, `BONUS.MMF` (all at the disc root; `Scooby.exe` is in `\INSTALL\HDINSTALL\`, so it is not used) |
| Gen 3 | Case File #1 | `Case File #1.exe` (in `\MUSEUM\`), `Museum.MMS` (in `\MUSEUM\Scripts and Resources\`), `MuseumCD.MMP` (in `\Scripts and Resources\`) |

Case File #2 runs a different engine and has no entry ([WP-005](work-packets/WP-005-engine-family-check.md)). Signature files are the ones WP-012 matches. Earlier drafts of this table listed `libexpat.dll` and loose `*.xml` files for Gen 3; the XML is inside the MMFW archives.

Match on file presence, size and MD5. The MD5 covers the first 5,000 bytes, the advanced detector's default, so detection stays fast on 100 MB archives. Never match on ISO filename or disc directory layout.

**Per-entry generation flag.** Each detection-table row carries a `gen` field (or equivalent flag in the `flags` bitfield) recording which generation the title belongs to. The engine reads this at startup and selects the appropriate archive parser, config parser, and cutscene path. This is the load-bearing piece — without it, the engine would need either runtime format sniffing (slow + brittle) or per-title hardcoded paths (PR-blocking).

**Upstream reference:** `engines/advancedDetector.h`; `engines/<engine>/detection_tables.h` patterns across existing engines. For multi-format engines see existing engines with a `flags` field carrying format-version info (e.g. AGI's `GType_*` field).

**Acceptance criterion:** Each of the four in-scope ISOs is detected with the correct generation flag (Showdown=1, Phantom=1, Jinx=2, Case File #1=3). *Activity Challenge* is detected as Gen 2 ([WP-013](work-packets/WP-013-activity-challenge-engine-check.md)); it is not in a Phase 5 tier yet, so it stays `ADGF_UNSUPPORTED`. Case File #2 (a different engine, per WP-005) and Case File #3 (a Director title) are not detected. No false positives on a directory containing unrelated DOS/Windows-era game files. *(Revised 2026-11-14 by WP-012; the original asked for five ISOs with Case File #2 as Gen 3.)*

**Implementation notes:** WP-012 (2026-11-14). `detection.h` declares:

```cpp
enum TerraglyphGeneration { kGen1 = 1, kGen2 = 2, kGen3 = 3 };

struct TerraglyphGameDescription {
	AD_GAME_DESCRIPTION_HELPERS(desc);

	ADGameDescription desc;
	TerraglyphGeneration generation;
};
```

The engine reads it with `TerraglyphEngine::getGeneration()`. `detection_tables.h` has five entries (the fifth added after WP-013):

| Game id | Title | Generation | Flag |
|---|---|---|---|
| `showdown` | *Showdown in Ghost Town* | 1 | `ADGF_UNSTABLE` |
| `phantomknight` | *Phantom of the Knight* | 1 | `ADGF_UNSTABLE` |
| `jinxsphinx` | *Jinx at the Sphinx* | 2 | `ADGF_UNSUPPORTED` |
| `casefile1` | *Case File #1: The Glowing Bug Man* | 3 | `ADGF_UNSUPPORTED` |
| `activitychallenge` | *Activity Challenge* | 2 | `ADGF_UNSUPPORTED` |

- **Game ids.** `phantom` and `jinx` are already used by MADS (*Return of the Phantom*) and Glk/Adrift. Two engines with the same id make a bare id on the command line ambiguous, so the entries use `phantomknight` and `jinxsphinx`. `activity` is SCUMM's (*Putt-Putt & Fatty Bear's Activity Pack*), hence `activitychallenge`.
- **Flags.** Gen 1 is `ADGF_UNSTABLE` while it is being built. Gen 2 and Gen 3 are detected but `ADGF_UNSUPPORTED`, so the launcher refuses to start them until their archive readers exist. Moving an entry to a playable flag is a Phase 3 or Phase 5 change, not a table restructure.
- **Directories.** `_maxScanDepth = 3` and `_directoryGlobs` = `scooby`, `jinx`, `museum`, `scripts and resources`. Matching is by base name. The disc root works for all five titles. *Activity Challenge*'s three signature files are at the root, so it needs no glob. For Showdown and Phantom the `\scooby\` directory alone also works. Jinx and Case File #1 keep their signature files in two directories, so they need the root.
- **Values.** Sizes and MD5s are in the fork's [`detection_tables.h`](https://github.com/barefootbetters/scummvm/blob/scooby-engine/engines/terraglyph/detection_tables.h). The sizes match the [`tools/exes/` identity tables](../tools/exes/README.md#currently-cached).

---

## 4. Resource access — `Common::File` and `Common::Archive`

**Requirement:** All disc reads go through ScummVM's file abstractions. The engine must not contain `fopen`, `std::ifstream`, `CreateFileA`, or any other direct file API.

**Upstream reference:** `common/file.h`, `common/archive.h`, `common/fs.h`. `SearchMan` for path resolution.

**Acceptance criterion:** A `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/` returns no matches outside comments. (`Common::File::open()` is permitted — only direct OS file APIs are banned.) The `TGIFILE.ART` parser opens its archive via `Common::File::open(name)` and exposes individual assets as `Common::SeekableReadStream`.

**Implementation notes:** WP-014 (2026-11-14). `Terraglyph::ArtArchive` (`engines/terraglyph/art_archive.{h,cpp}`) is a `Common::Archive` over the Gen 1 `TGIFILE.ART`.

- **Index.** The index is the room and object sector descriptors plus the name table ([tgifile-art §Header layout](formats/tgifile-art.md#header-layout)). The "asset entry table" this note first named turned out not to be offsets.
- **Members.** Room and object names are the members, looked up case-insensitively. Both titles' names are unique even ignoring case.
- **Streams.** `createReadStreamForMember()` opens its own `Common::File` and returns a `SeekableSubReadStream` over the block's whole sector span, which is what the original engine reads.
- **ANIM names** are not members. `findName()` resolves them to their id.
- **Validation.** `open()` checks every count, descriptor span, id and name against the file size and the descriptor arrays. It returns false with a warning rather than indexing bad data.
- **Startup.** The engine adds the disc's `scooby` directory to `SearchMan`, so a game added at the disc root finds the file. Then it opens `TGIFILE.ART` in `run()`, for Gen 1 only.
- **Debugging.** At `resource` level 2 the engine logs every block. At level 3 it also reads each one back through the archive and checks its size word. The console's `art_list` and `art_info` commands show the same index.

The grep in the acceptance criterion finds nothing in `engines/scooby/` at fork commit `155144012a`.

---

## 5. Graphics output

**Requirement:** Render through ScummVM's graphics manager (`OSystem::getPaletteManager()`, `OSystem::copyRectToScreen()`, `OSystem::updateScreen()`). No DirectDraw, no Direct3D, no platform surfaces. Palette handling per the `PaletteManager` interface.

**Upstream reference:** `common/system.h` (`OSystem`), `graphics/surface.h`, `graphics/paletteman.h`.

**Acceptance criterion:** Room 1 of *Showdown* renders at the original resolution in ScummVM's window on Windows, macOS, and Linux without per-platform code paths in the engine. *(Revised 2026-11-14 by WP-015: the original also asked for "the original palette", but there is none. Pixels are RGB565 truecolour, per WP-002 and WP-001.)*

**Implementation notes:** WP-015 (2026-11-14).

- **Screen.** The engine asks for 640 × 480 RGB565 (`initGraphics()`) and returns `kUnsupportedColorMode` if the backend can't provide it. It draws into its own `Graphics::Surface` and hands that to `copyRectToScreen()`. There are no per-platform paths.
- **Decoding.** `Terraglyph::Cel` (`engines/terraglyph/cel.{h,cpp}`) decodes one cel from a room or object block into 16-bit words plus a coverage map: transparent, opaque (mask A) or translucent (mask B). It handles RLE (big-endian words), raw (little-endian) and solid cels. Every run, offset and mask span is checked against the block and the image.
- **Drawing.** `drawRoomLayers()` draws each used layer slot's frame record in the opaque pass. Translucent (mask B) blending waits for sprites, since backgrounds have no mask B.
- **Checked on both Gen 1 titles.**
  - Every cel's pixels and coverage match `probe_art.py` (MD5 per cel): 9,111 in Showdown, 5,810 in Phantom.
  - The screen after drawing room 0 matches the probe's composite pixel for pixel.
- **Wide rooms.** Rooms 1,920 pixels wide show their left 640 pixels; scrolling is not done yet.
- **Whole rooms (WP-016, 2026-11-14).** `Terraglyph::RoomRenderer` (`engines/terraglyph/room.{h,cpp}`) builds a room as the original sets it up on entry. It creates the layer sprites, then one sprite per placement at step 0 of its sequence, in the traced sprite tree. Placement kinds come from `object.ini`, which is read through `Common::INIFile`. It paints back to front into a room-sized RGB565 surface. `Cel::draw()` copies opaque pixels and blends translucent ones with the original 565 blitter's formula and tables ([tgifile-art §Cel format](formats/tgifile-art.md#cel-format)).
  - For all 69 Showdown and 53 Phantom rooms, the draw order and room surface (MD5) match an exact 565 model.
  - An optional `start_room` key in the game's config domain picks the first room. It is a test convenience to revisit before Phase 5.
- **Animation (WP-017, 2026-11-14).** `Terraglyph::Room` keeps the sprite tree it builds on entry, and each placed sprite plays its sequence with the original player.
  - The engine loop runs `elapsed_ms × 36 / 1000` game ticks from `OSystem::getMillis()`, as `0x435BC0` does, and redraws when a step changes.
  - Cels are decoded once per room and cached.
  - All 122 rooms match a reference model at tick 0 and tick 37.
- **Hotspots and exits (WP-018, 2026-11-14).**
  - Placements start as their kind's constructor starts them: clickables and `OBJ_GHOST` stopped, the ghost hidden.
  - `Room::hitTest()` is the original hit walk, with both test types.
  - The cursor is drawn in software as an `OBJ_CURSOR` sprite at the mouse, playing the hovered object's rollover or `ANIM_CURSORARROW`. There is no `CursorMan` cursor, so translucent cursor edges blend like any sprite.
  - Clicking an exit loads `destinationroom=` directly.
- **The inventory and the toolbar (WP-023, 2026-11-14).**
  - `Terraglyph::Inventory` lasts the whole game. On each room entry it adds the toolbar to the room's sprite tree, as root sprites the engine owns. The toolbar is the van and what it tows, placed relative to their parents.
  - The game cursor (an item in use, or the arrow) is the cursor the sprite shows when the hovered object has no rollover.
  - Clicks reach the inventory as the original's do, in its tick order: the toolbar first, then the room's objects, then the game's wrong-item check.
- **Gen 2 (WP-149, 2026-12-10).** *Jinx*'s art is 32-bit, so `run()` asks for an RGBA32 screen when the game is Gen 2. Gen 1 keeps RGB565, and its self-test is unchanged.
  - `Terraglyph::MmfwPictures` (`engines/terraglyph/mmfw_picture.{h,cpp}`) reads a `.MMP` archive's type block and decodes a picture by index into an RGBA32 `Graphics::ManagedSurface`, the alpha turned to 255 for opaque ([mmfw-pictures](formats/mmfw-pictures.md)). The row table gets the original's own checks (`0x4107C0`) before anything is drawn. The LZO1X decoder (`lzo1x.{h,cpp}`) checks every read and write against its buffer.
  - All 3,704 of *Jinx*'s pictures match `tools/Get-MmfwPicture.ps1` (MD5 per picture), checked by the self-test.
  - A normal launch draws the main menu (since WP-151, built from the scripts; with its cursors and buttons since WP-152; its Quit button opens the Quit scene since WP-153, its Sound button the Sound scene since WP-154, its New Mystery the Sign In scene since WP-155, a new player's Play the Level scene since WP-156, its level the Game Center since WP-157, the Game Center's clicks, exits and idle timer since WP-158, its toolbar since WP-159, the toolbar's Suspects and Clues scene since WP-160, the films since WP-161, the toolbar's Diary since WP-163, the Servants Chamber by the console's `scene_go 18` since WP-167, the Town from the Game Center's left exit since WP-168, the Pizzeria from the Town since WP-169, the Pyramid Center and the Souvenir shop from the Game Center since WP-170, the Pyramid Entrance from the Pyramid Center since WP-171, the Pyramid Interior from the Pyramid Entrance since WP-172, and the King's Chamber from the Pyramid Interior and the chase from there since WP-174; below) and stays open, with the console available: `mmfw_list`, `mmfw_info`, `pict_info` and `pict_show`. Gen 1's other commands aren't registered, because they need its rooms and inventory. A picture is shown from its top left corner over black. The self-test run returns before the window's loop.

---

## 6. Audio

**Requirement:** All audio plays through `Audio::Mixer` via the engine's `_mixer` member. Decoders come from `audio/decoders/` if a standard codec is identified in Phase 1; otherwise a new decoder lives under `audio/decoders/` and is contributed alongside the engine PR (or carried in-engine if it is genuinely Scooby-specific).

**Upstream reference:** `audio/mixer.h`, `audio/audiostream.h`, `audio/decoders/` (raw, ADPCM, MP3, Vorbis, FLAC).

**Acceptance criterion:** Music, SFX, and voice all route through `Audio::Mixer`. Volume sliders in the ScummVM Options dialog control the engine's audio correctly. No direct DirectSound or platform audio calls.

**Implementation notes:** WP-019 (2026-11-14). The Gen 1 audio is uncompressed PCM ([audio-archives](formats/audio-archives.md)), so the engine needs no new decoder and no licensed code.

- **`Terraglyph::SoundArchive`** (`engines/terraglyph/sound_archive.{h,cpp}`) reads one `.dat` file.
  - It checks the header, the name index and every clip header against the file.
  - A clip opens with `Audio::makeRawStream()`, as 16-bit little-endian signed (or 8-bit unsigned) samples, mono or stereo. The stream is a sub-stream of its own `Common::File` that starts on the sector after the clip header.
- **`Terraglyph::Sound`** looks names up in `Sfx.dat`, `Voice.dat`, then `Music.dat`, the original's order (`0x434DC0`).
  - Each file plays on its own mixer type: `kSFXSoundType`, `kSpeechSoundType` and `kMusicSoundType`. So the ScummVM volume sliders apply per file.
  - The clip's volume byte (a percentage) becomes the channel volume.
  - Clips with the loop flag wrap in `makeLoopingAudioStream`. Pan is 0 on every clip, so the balance stays centred.
- **Checks.** Every clip's PCM matches `probe_audio.py` by MD5: 1,165 Showdown clips and 1,067 Phantom clips.
- **Testing aids.** The console's `sound_play` and a `start_sound` config key play a clip. Like `start_room`, the key is a test convenience to revisit before Phase 5.

**WP-020 (2026-11-14): a handle per file, and lip sync.**

- `Sound` keeps one `Audio::SoundHandle` per file, so a voice line no longer stops the music. The original keeps a buffer per clip; two clips from one file can't overlap here, and the transition never needs them to.
- `SoundArchive::readLipSync()` reads a clip's lip-sync bytes. `Sound::getLipShape()` returns the shape at `trunc(fps × seconds played)`, with the time from `Audio::Mixer::getElapsedTime()`. The original divides DirectSound's play cursor by the bytes per second (`0x442DD0`).

**WP-055 (2026-11-16): a handle per sound effect.**

- `Sfx.dat`'s clips each play on a handle of their own, as `0x43CC20` gives each a buffer: another effect plays on, and the same effect starts again. Pie Noon needs it: the clock's chime and its last tock play in the same tick, and the room waits for the chime.
- At most 16 earlier effects play at once; past that the oldest stops. ScummVM's mixer has 32 slots, and the checks play hundreds of effects in seconds.
- Speech and music keep one handle each. The original makes a stream for each voice clip too, so voice lines may overlap there; that is not done here.

**Voice streams (2026-11-16): a handle per voice line.** Traced in [scooby-exe](formats/scooby-exe.md#voice-lines-overlap-2026-11-16).

- `Voice.dat`'s lines each play on a handle of their own, as `0x43CC20` makes each a stream and frees no other: an earlier line plays on to its end. WP-021's ghost scare now plays the gang's `Global.Scared` lines together, not only the last.
- A line played again starts on a new handle. The old one plays on, but the clip's name no longer finds it: `stopClip`, `stopEffects` and the readers see the new one, as the original's clip entry holds only its newest stream.
- The driver has four streams, shared by voice and music. With four playing, a line or track plays nothing; the original logs `Failed to create stream`, and the fork logs it on the `audio` channel. So the mixer holds at most 21 of its 32 slots: four streams, the effect played last and 16 earlier effects.
- `isPlaying()`, `getPlayingName()` and `getElapsedMillis()` still read the clip played last, which is now the newest line. Only the engine's audio log and the menu check read them. The original's readers (over, lip sync, seconds, stop) all go by clip, as the fork's by-name calls do.
- Two places relied on the single voice handle:
  - **The ghost's scare** (state `0x12`) now stops the line the character was saying before its `Global.Scared` line, as `0x405190` does (`0x434CB0` on `+0x7C`).
  - **A room's unload** now stops the effects and voice lines, not the music, as `0x435CD0` does (`0x434E10`). Without it, earlier rooms' lines filled the four streams during the checks, which run faster than real time, and the open safe's scene played nothing.
- Live, in Phantom's Souvenir Shop with `ghost_chance=1`, the room's music playing: `Ghost_Appears`, then Daphne's, Fred's and Velma's scared lines together. Shaggy's found no stream, as in the original. There is no Scooby line on that disc.
- **Checks** (TerraGlyph-only build, 0 warnings in `engines/terraglyph/`), against WP-056's run:
  - the chase check matches its reference (Showdown 214 lines, Phantom 7);
  - the room check is identical (69 and 53 rooms);
  - the other script checks are identical but for the clue the profile check imports, which comes from the clock-seeded random source.
  - Fork commit [`c20eefa4ad`](https://github.com/barefootbetters/scummvm/commit/c20eefa4ad).

**WP-166 (2026-12-19): the self-test's audio clock.**

- **Why.** The Gen 1 self-test runs its ticks as fast as the machine goes, but its clips played on the audio device's mixer, which ends them in wall-clock time. So the four-stream refusals, when a character stopped talking, the lip-sync position and the music group's next track depended on the runner's speed, and a slow run failed the gate twice.
- **In the engine.** `Sound::setTickClock()` plays the self-test's clips through an `Audio::MixerImpl` of `Sound`'s own; `tickClock()` pulls one tick of samples from it (1,225 frames at 44,100 Hz). Elapsed time is counted in ticks, since `Channel::getElapsedTime()` adds the wall clock. Every path that ticks the self-test ticks the clock; the game plays on the device's mixer as before ([self-test](reference/self-test.md#the-audio-clock)).
- **Self-test.** The baseline moved once, on Jeff's accept: *Showdown* 22,775 lines changed and 2,633 added, *Phantom* 1,816 and 1,001, nearly all lip-sync lines and the music group's turns. *Jinx* is unchanged.

Which sounds play when, beyond the exit scenes (room music, ambience), is room code.

**Gen 2 (WP-150, 2026-12-10): the `MMFW` sounds.** *Jinx* stores its sounds raw, as DPCM or compressed ([mmfw-sounds](formats/mmfw-sounds.md)).

- **`Terraglyph::MmfwSounds`** (`engines/terraglyph/mmfw_sound.{h,cpp}`) reads a `.MMA` archive's type block and decodes a sound by index, whole, into a raw stream of its own. The longest sound on hand is 6 MB.
- **The codecs** are in `mmfw_codec.{h,cpp}`. The compressed one stays in the engine's folder, as this section allows for a codec only these games use. It checks every read against its frame, and refuses a frame with bits left over.
- **The tables** (`mmfw_codec_tables.h`) are written by `tools/New-MmfwCodecTables.ps1` from *Jinx*'s `Scooby.exe`. Don't edit them by hand.
- **Arithmetic.** The codec works in double precision, so its samples are the probe's to the last bit. All 1,812 of *Jinx*'s sounds match `tools/Get-MmfwSound.ps1` (MD5 per sound), checked by the self-test.
- **Volume.** `runGen2()` calls `syncSoundSettings()`, so the ScummVM sliders apply. A sound with lip sync plays as `kSpeechSoundType` and any other as `kSFXSoundType`. Which sounds are music is in the scripts.
- **Console.** `snd_info` describes a sound, `snd_play` plays it and closes the console, which would pause it, and `snd_stop` stops it. A plain launch is silent (WP-150 D1).

**Gen 2 (WP-151, 2026-12-11): the `MMFW` scripts.** *Jinx*'s `Mummy.mms` is a database of typed objects that the game's scenes are built from ([mmfw-scripts](formats/mmfw-scripts.md)).

- **`Terraglyph::MmfwScripts`** (`engines/terraglyph/mmfw_script.{h,cpp}`) reads the block, every object and the references. It refuses the archive whole, with a warning naming the fault, if any check fails. Five types' fields are read: `MummyApplication`, `MainMenuScene`, `ThreeStateButton`, `Picture` and `Sound` (WP-151 D2).
- **`MmfwArchive`** accepts the little-endian `II` header for the tag `Scripts` only, and names the members `#0000`, `#0001`, … as the archive has no names.
- **The launch** builds the main menu from the scripts: `theMummyApplication` (object 0) at `0x88` gives `theMainMenuScene`, whose background and buttons are drawn by layer over black. The buttons are shown at rest. WP-151 left it silent and without input (WP-151 D1); WP-152 adds both (below). In *Jinx* each button at rest equals the background under it, so the screen matches `BKGD_MainMenu.PICT` alone.
- **Self-test.** All 1,666 objects match `tools/Get-MmfwScript.ps1` (MD5 per object), and every reference in the five types is followed (`script check`). The menu is composed and its MD5 logged (`menu built`).
- **Console.** `mms_list [type]` lists the objects, or one type's. `mms_info <object>` shows an object's records, with references named. Unmapped types are shown as 16-bit words.
- *Activity Challenge* and *Case File #1* are read by the probe only (WP-151 D3).

**Gen 2 (WP-152, 2026-12-11): the cursors and the main menu's input.**

- **`Terraglyph::MmfwCursors`** (`engines/terraglyph/mmfw_input.{h,cpp}`) reads `theGameCursors` (the application's `0xBC`) and decodes each cursor's frames: still below ID 151, every frame from 151 on, as *Jinx*'s code splits them. A cursor that fails is left out, with a warning naming it.
- **The cursor** is ScummVM's (`CursorMan`), given the game's 32-bit picture with its alpha and hotspot (WP-152 D2). An animated cursor steps through its frames at its frame time (milliseconds, Inferred). If a cursor is missing, or the backend lacks `kFeatureCursorAlpha`, ScummVM's Windows arrow is shown, made 32-bit, with a warning once per cursor.
- **`Terraglyph::MmfwMainMenu`** builds the menu and runs its buttons as the game's mouse region does: state 1 under the mouse (offset 18), state 2 pressed (offset 14), state 0 on leaving. The hit test is per pixel: only opaque pixels hit. A click is a release over the button after a press on it, and entering clears the press. The cursor is the button's (`pawOpenCursor`) over a button, else 100 (`arrowCursor`).
- **What the menu does.** New Mystery and Sound say their names when the mouse enters them (D3). A click is logged, with a warning naming the scene the game would open (`theQuitScene`, `theSignInScene`, `theSoundScene`, or Play's run-time slot), and the menu stays (D1). ScummVM's own quit still works.
- **Self-test.** A `cursor` line for each of the 61 cursors, a `cursor frame` line with each frame's MD5, and a `cursor check` line at `resource` level 3. At `graphics` level 3, a scripted pass over the menu with no window: each button under the mouse, pressed, released and left, with the state's picture, the menu's MD5, the cursor and the click (`menu input`).
- **Console.** `mms_info` shows `CursorSet`, `Cursor` and `RawPicture` with references named.

**Gen 2 (WP-153, 2026-12-12): the Quit scene and the animation steps.**

- **Scenes by number** (WP-153 D3). `runGen2()` keeps the next and the previous scene number, as the application's `+0x184` and `+0x188`, and builds each scene from its number: 8 the main menu, 4 the Quit scene, 50 the end. A menu click whose scene isn't built keeps WP-152's warning, and the menu stays.
- **`Terraglyph::MmfwButtonScene`** (`mmfw_input.{h,cpp}`) holds the buttons' input, shared by `MmfwMainMenu` and the new `MmfwQuitScene`. A scene can lock its buttons: after that, events change nothing and the cursor is 100. The scene's other pictures are drawn among the buttons by layer.
- **`Terraglyph::MmfwAnimation` and `MmfwAnimPlayer`** (`mmfw_anim.{h,cpp}`) read and run an `Animation`'s steps as *Jinx*'s runner does (WP-153 D2). The header gives the sprites and sound channels. Each frame runs its steps up to the next op 5, then waits its time, in ms (Inferred); a time below 1 holds it. Ops 5–11 run: frames with labels and repeats, sprites, pictures, channels, sounds, keyed callbacks and jumps. Ops 12–15 are warned of and skipped. A step that fails its check is warned of at load, naming the animation and the step, and skipped, so a damaged animation never stops the scene. Each channel has its own sound handle.
- **The Quit scene.** Its background, Yes and No, and `QUITscooby` at layer 201 from label 2. The mouse over Yes or No starts label 146 or 145, and leaving starts 2. A click locks the buttons and starts 147 or 148, with a callback under key 0. When the line's op 10 key 0 fires it: No goes back to the previous scene; Yes skips the save step (there is no signed-in player yet) and goes to scene 50, which calls `quitGame()` (WP-153 D1). After a clean quit ScummVM closes, unless its option to return to the launcher when leaving a game is set (`base/main.cpp`).
- **Self-test.** At `resource` level 3, an `animation` line for each of *Jinx*'s 134 animations, and an `animation check` line. Each line equals the probe's `animations.csv` row. At `graphics` level 3, a scripted pass of the Quit scene (`quit scene`): opened from the menu's Quit, each event's label, each frame stepped by count with its sprites and the scene's MD5, and where each click ends. Both come after WP-152's lines.
- **Console.** `mms_info` shows `QuitScene`, and `Animation` as its steps by op with each frame's label.

**Gen 2 (WP-154, 2026-12-12): the Sound scene and the sliders.**

- **Scene 9.** The menu's Sound opens `Terraglyph::MmfwSoundScene` (`mmfw_input.{h,cpp}`), built from the application's `0x90` as `SceneSoundMenu` builds it: the background, the back vase and three sliders. The vase goes back to scene 8, with cursor 151 and the scene locked. The scene's field 4 isn't read by the game's code, so no music plays (D2).
- **`Terraglyph::MmfwSlider`** is a knob on a groove, as `SliderMolecule` makes it. A press keeps the knob's offset from the mouse; while held, the knob follows the mouse's x, held between the groove's ends at the left end's y; the release ends it. Its value is 0–1024, from the knob's place, truncated both ways as the game's is. A slider whose groove isn't level and left to right, or whose knob doesn't decode, is warned of, naming it, and left out; the scene opens without it.
- **The volumes are ScummVM's** (D1): music is `music_volume`, dialog `speech_volume`, effects `sfx_volume`. A knob starts at its volume × 4. Music's volume follows its knob as it moves; dialog's and effects' are set when theirs is let go, and their sample plays on the scene's one sound handle. A volume is the value / 4, truncated, then `syncSoundSettings()`; opening the scene writes nothing. The settings are written to disk as the scene closes, if a volume changed, so ScummVM's options dialog shows the same values and they outlast a restart.
- **Self-test.** At `resource` level 3, a `slider` line for each `Slider` and a `sound scene` line for each `SoundScene`, then `sound check`; each equals the probe's `sound.csv` row. At `graphics` level 3, a scripted pass of the Sound scene (`sound scene`) from known volumes (192, 128, 64): opened from the menu's Sound; each knob pressed, dragged past both ends and across the groove, and let go, with its place, value, the volumes and the scene's MD5 at each step, and each sample with its mixer type and volume; then the vase to scene 8. The three volumes are put back at the end. Both come after WP-153's lines.
- **Console.** `mms_info` shows `SoundScene` and `Slider`.

**Gen 2 (WP-155, 2026-12-13): the Sign In scene and the players.**

- **Scene 5.** The menu's New Mystery opens `Terraglyph::MmfwSignInScene` (`mmfw_input.{h,cpp}`), built from the application's `0x94` as `SceneSignIn` builds it: the background, 42 buttons, the typed name and the four-row player list. The first Sign In since the launch starts `GameCenter.aif`, looping (Inferred). The opening line plays, and after 30 s with no typing an idle prompt plays, drawn from the engine's random source.
- **Text** (`mmfw_text.{h,cpp}`): a `Letter` font maps letter IDs to pictures; `layoutText` places them left to right by width, as `TextDisplay` draws. A letter the font lacks is skipped. A font that fails its check is warned of once, naming it, and the row or name is drawn without it.
- **Typing** by button or key: at most 10 letters, no leading or double space, backspace. Enter is Play (Inferred), Delete deletes the selected player. The list scrolls with its arrows, which are disabled at the ends (`MmfwButtonScene` can disable a button); one press selects a row, two press Play.
- **Players** (D1) are ScummVM saves named after them, holding the game state as the game's `.sav` lays it out (version 6, the name as letter IDs, 91 flags, 26 slots, the lists, `0xDEADDEAD`, five more values). They are listed by name ignoring case, and show in ScummVM's own save list. Gen 1's save body is unchanged; the body is chosen by generation. The Quit scene's Yes saves the signed-in player.
- **Play** loads a saved player, makes a new one, or plays the name prompt. Its line then leads to scene 3 (a new player) or the player's slot 2 (12); neither is built, so a warning names it and the menu comes back, signed in (D2). Quit's line leads to scene 4. The volumes stay ScummVM's.
- **Self-test.** At `resource` level 3, a `sign in` line for each of the five types' objects, then `sign in check`; each equals the probe's `signin.csv` row. At `graphics` level 3, a scripted pass of the scene (`sign in scene`) in *Jinx*'s own empty save folder: typing, Play, D2, the list, arrows, one and two presses, Delete, Play with no name and Quit, with the typed name's MD5 at each step. It deletes every player it makes. These come after WP-154's lines.
- **Console.** `mms_info` shows `SignInScene`, `Letter`, `TextDisplay`, `SelectableTextDisplay` and `CharacterToLetterMap`.

**Gen 2 (WP-156, 2026-12-13): the Level scene and the new mystery.**

- **Scene 3.** A new player's Play opens `theLevelScene`, built from the application's `0x98`: the background and Spooky, Spookier and Spooktacular, each speaking its name under the mouse. Sign In's music plays on; the scene's own music field isn't read, as in the game.
- **The click** sets the level in slot 3, shows wait cursor 151, refuses any other click, draws the mystery, saves the player, and goes to scene 12, the Game Center. Scene 12 isn't built, so a warning names it and the menu comes back, signed in. A saved player's Play goes to scene 12 the same way.
- **The mystery** (`Terraglyph::MmfwMystery`, `mmfw_mystery.{h,cpp}`) follows `0x4013E0` draw for draw (D1): the game's Park–Miller generator and shuffled decks, seeded from the engine's `RandomSource` instead of the clock, so `random_seed` makes it repeatable. It writes slots 7–20: the culprit, five clues allowed at the level with one or two red herrings, and the final clue ([mmfw-scripts](formats/mmfw-scripts.md#the-mystery)). A `culprit` key in the game's ScummVM config sets the culprit (D2): `SUSPECT_HELMUT`, `SUSPECT_STARRY`, `SUSPECT_ISHMAEL`, `SUSPECT_JOSEPH` or `SUSPECT_TURNBUCKLES`, matched exactly; anything else draws one. It isn't shown in ScummVM's options.
- **A damaged object** is warned of, naming it: a level voice that isn't in the sounds leaves its button silent, and a clue that isn't a `ClueInformation` is left out of the draw. Seven of the game's own clues name sounds past `Mummy.MMA`'s last member; they're noted, not failed.
- **Self-test.** At `resource` level 3, a `level` line for each object of the five types, then `level check`; each equals the probe's `level.csv` row. At `graphics` level 3, a scripted pass of the scene (`level scene`): Sign In to scene 3, the voices, a mystery at each level and for each `culprit` name, each checked against the rules and read back, and a second click refused. It deletes every player it makes. These come after WP-155's lines. They change ten of WP-155's: a new player's Play now opens scene 3 instead of warning that it isn't built.
- **Console.** `mms_info` shows `LevelScene`, `ClueList`, `SuspectList`, `ClueInformation` and `SuspectInformation`; `mystery` prints the signed-in player's level, culprit and clues by name.

**Gen 2 (WP-157, 2026-12-14): the Game Center and the room engine.**

- **Scene 12.** A level's click opens `theGenterCommonInfo`, a `CommonInteractionScene` (`Terraglyph::MmfwRoom`, `mmfw_room.{h,cpp}`): the background, the music, the five avatars at rest, the still picture and animation, and the clickables and exits as regions. Tags the room doesn't use yet are read and logged.
- **The arrival** is chosen as `0x437230` does: the first arrival for a player whose mark for the room is 0; otherwise the logic pool's sequence, or the entrance set's by the scene before (first time, then one of the others). Then the startup pool's sequences run silently. Closing the room sets its mark, and the player is saved.
- **The sequence player** (`Terraglyph::MmfwSequencePlayer`, `mmfw_sequence.{h,cpp}`) runs `0x440490`'s ops 0–5, 15, 16 and 29–34, with the talk and animation waits; the clicks packet's ops are logged by name and skipped. The logic conditions follow `0x437550`.
- **Lip-sync.** An avatar's line goes to its talking label and plays on the voice channel. Every 80 ms tick its mouth is picked from the sound's own lip-sync bytes, as `LipsThread` (`0x441C70`) does ([mmfw-sounds](formats/mmfw-sounds.md)).
- **Films** were named in a warning and skipped (D1) until WP-161. **After the arrival** the room stays, and a click on the gang, a clickable or an exit is logged naming what it would run (D2).
- **Self-test.** At `resource` level 3, a `room` line for each object of the 17 room types, then `room check`; each equals the probe's `rooms.csv` row. At `graphics` level 3, the Game Center's pass (`game center`): the first arrival, the mouths, the save, and visits from Sign In and scene 21. These come after WP-156's lines. They change five of its lines: a level's click now opens scene 12 instead of warning that it isn't built.
- **Console.** `mms_info` prints the room types' records; `seq_play <name>` plays a sequence in the open room.

**Gen 2 (WP-158, 2026-12-14): the Game Center's clicks, exits and idle timer.**

- **The states.** The room keeps *Jinx*'s normal, sequence and leave states (`mmfw_room.{h,cpp}`). A click while a sequence plays does nothing.
- **The clicks**, each through the logic pool first. An avatar answers as `0x42FBF0` does: a line in turn with its mouths, or a fidget. A clickable plays its labels 2, 3 and 4 in turn. A still picture or animation plays its statement's sequence: the ushabti puts item 7 in the player's items, hides itself and its sparkle, and sets flag 87, so the startup pool hides it on every later visit. A click lands on a sprite's opaque pixels.
- **The exits.** While flag 5 is 0, the Sphinx and pyramid exits play a Scooby Snack line by slot 25 and the room stays (`0x44DCB0`). Otherwise the exit set's sequence, chosen as the entrances are, then the leave: the room closes with its mark, the player is saved, a warning names the scene, and the main menu comes back signed in (D1).
- **The idle timer** (D2, `0x42FF30`): every 5,000 ms in the normal state, four fidgets, then a line or a timeout sequence. A click on the gang, a clickable or an exit restarts it.
- **Sequence ops** 7 (an item into the player's items), 13 and 14 (a still picture or animation shown or hidden). Op 10, the toolbar, was logged and skipped until WP-159.
- **Fixes to WP-157's room.** The avatars' animation keys are caught: 0 back to rest, 2 held, and Scooby's 1 clears his busy byte. The placed animations and the clickables start at their first label, so they're drawn.
- **Self-test.** At `resource` level 3, a `clicks` line for each `CharacterWithSound`, then `clicks check`; each equals the probe's `clicks.csv` row. At `graphics` level 3, the clicks pass (`game center clicks`): the gang, the clickables, the ushabti, the exits, ten idle ticks equal to the probe's `-Idle`, the save, and the room again. These come after WP-157's lines. They change 71 of them: its four room summaries, and the key, picture-open and screen lines that the fixes above change.

**Gen 2 (WP-159, 2026-12-15): the toolbar, the inventory, snacks and Scrappy's help.**

- **The toolbar** (`mmfw_room.{h,cpp}`) is built from the room's tag 9 and drawn in a viewport of its own over the room. The Mystery Machine slides it open and shut on the game's tick and step (`0x444BF0`). The refresh (`0x401D20`) fills four slots from the player's items, shows the snack count over its box, and the Diary while flag 4 is set.
- **The buttons.** Main menu: its sound, the player saved, the menu signed in. Suspects and Clues, and the Diary: a warning names scene 10 or 11, and the room stays (D1). Since WP-160 Suspects and Clues opens its scene.
- **The inventory state.** An item picked up becomes the cursor (`0x8A` + its number). It goes through the logic pool; if nothing holds, one of the gang says the next wrong-item line and the item goes back to its slot.
- **The snack state** (D2). Scooby or Shaggy eats: label 199, flag 5 set, one snack fewer, the toolbar shut. Flag 5 opens the Sphinx and pyramid exits. A new player starts with one snack.
- **The help state** (D2). Scrappy says the hint of an exit, one of the gang or a still picture. The hints are `HD.MMA` sounds.
- **Sequence ops** 7 whole (its pairs, the toolbar), 8 (an item taken), 10 (the snack box shakes) and 12 (the Diary shown).
- **Self-test.** At `resource` level 3, a `toolbar` line for each of 78 objects, then `toolbar check`; each equals the probe's `toolbar.csv` row. At `graphics` level 3, the toolbar pass (`toolbar pass`), after WP-158's. They change 114 *Jinx* lines: 61 of the Game Center's screens, 4 op lines, and 49 `room` lines whose hints are now read as sounds.

**Gen 2 (WP-160, 2026-12-15): Suspects and Clues, and how a clue is given.**

- **The scene** (`MmfwSuspectsScene` in `mmfw_input.{h,cpp}`, `runSuspectsScene()`) is scene 10, a button scene as Sign In and Level are ([format](formats/mmfw-scripts.md#suspects-and-clues)). Flags 73 to 77 put the suspects met on the board, and flags 67 to 72 the clues found, by the IDs in slots 9 to 14.
- **The arrival.** Shaggy's line plays under the wait cursor, and clicks do nothing until it ends. If flag 66 was set, the newest clue then speaks, once.
- **The clicks.** A suspect or a clue says its line; the mouse over a clue shows its text; the vase goes back to the scene before (31 from 27). Left alone, an idle line every 30 seconds.
- **The final clue** changes Shaggy's line and the idle lines and takes the vase away. A click on a suspect is then the accusation: a warning names the suspect and scene 6, which isn't built, and the main menu comes back with the player signed in and the save as it was (D1).
- **A disabled button is hidden** (`0x4117D0`), not only out of the mouse's reach. Sign In's two arrows use the same call, and look no different: the background has both painted in, the same as their pictures at rest.
- **Sequence ops** 9 (change scene: the room leaves at its next update) and 11 (the next clue, then flag 66) (D2). No room with a "gets a clue" sequence is built, so the console's `seq_play` in the Game Center is the way to run one.
- **Self-test.** At `resource` level 3, a `suspects` line for the scene, then `suspects check`; it equals the probe's `suspects.csv` row. At `graphics` level 3, the suspects pass (`suspects pass`), after WP-159's. 47 *Jinx* lines change: the 34 `level` lines of the clues and suspects, whose fields get their right names, and 13 of WP-159's pass, whose Suspects and Clues click moved to the new pass.

**Gen 2 (WP-161, 2026-12-16): the films, and Escape.**

- **The films** (`mmfw_film.{h,cpp}`, [format](formats/mmfw-films.md)). `MmfwFilms` reads a `.MMF` archive's type block. `MmfwFilmReader` reads a film's chunks one at a time, so no film is held whole. `MmfwFilmPlayer` shows each frame when it is due and queues each track on the mixer: the first two as speech, the third as effects, the rest as music.
- **Op 4** plays its film and the sequence waits. While a film or op 5's animation plays, the room and the toolbar aren't drawn and take no clicks. A film that can't be read warns, naming it, and the sequence goes on.
- **A late film waits for its sound.** The game silences it until its end instead. The room's clock is `getTotalPlayTime()`, which stops with the mixer while the engine is paused.
- **Escape** (D1) runs the rest of the sequence silently, as `0x4401A0` does: items, clues, flags, music and scene changes still happen. ScummVM's Skip action sends it, from the key or a gamepad's Y.
- **Self-test.** At `resource` level 3, a `film` line for each of the 76, then `film check`; each equals the probe's `films.csv` row. At `graphics` level 3, the passes of WP-157 and WP-160 play their films, and the films pass (`films pass`) comes after WP-160's lines. Ten *Jinx* lines go: nine "isn't played" warnings and the first visit's summary.
- **Console.** `film_info <archive> <film>` gives a film's facts; `film_play <film>` plays one in the open room. `seq_play` goes through the room's sequence state, so the idle timer can't take its place.

**Gen 2 (WP-163, 2026-12-18): the Diary, scene 11.**

- **The scene** (`MmfwDiaryScene` in `mmfw/input.{h,cpp}`, [format](formats/mmfw-scripts.md#the-diary)) is a button scene, built from `theDiaryScene`. Button 0's three pictures are a copy of the room's last frame, toolbar and all; button 1 is the book's right edge. The page player runs `TDdiary` from the five pages' labels and holds at key 0; each page's voice plays as speech.
- **The clicks.** Button 1 plays the next page and wraps after the fifth (D1). It stops the page's voice at the click (`0x4064F0`; until 2026-12-31 the voice ran on for 1,245 ms). Button 0 and Escape go back to the scene the Diary was opened from, which plays no entrance. The toolbar's Diary button leaves the room for scene 11, in place of WP-159's warning.
- **The mouse.** `TDdiary`'s sprites take the mouse and answer with nothing, as `0x412A40` does, so a click on the book does nothing. The button scene's hit threshold is now per scene: the Diary hits on alpha 1 and up, the game's `0xFE` (`0x43C650` → `0x4251C0`); the other button scenes keep 255.
- **Self-test.** At `resource` level 3, a `diary` line for `theDiaryScene`, then `diary check`; it equals the probe's `diary.csv` row. At `graphics` level 3, the Diary's pass (`diary pass`), after WP-161's lines. 12 *Jinx* lines change: WP-159's three "scene 11 isn't built" lines go, and the toolbar pass's clicks after the Diary renumber.
- **Console.** `mms_info` prints `DiaryScene` and `PageSetList` records. `seq_play theServantsChamberSequenceYesDaphneDiarySelected` in the Game Center gives the Diary, once the room is at rest.

**Gen 2 (WP-164, 2026-12-19): one hit test, the game's.**

- **The test** (`mmfwPixelHits()` in `mmfw/picture.{h,cpp}`, [format](formats/mmfw-scripts.md)) is the game's `0x425040` with the stage's threshold, `0xFE`: a point hits when it is inside the picture and the picture has no alpha mask or the pixel isn't wholly clear.
- **Who calls it.** The room's `hitsAt()` (was `opaqueAt()`, which already tested this way) and so the toolbar; every button scene's `hitTest()` and `findPoint()`; the Diary's blocking layers; and the Sound scene's knob, which is a picture's sprite in the game (`0x433150` → `0x425270`). The per-scene `_hitAlpha` is gone: the main menu, Quit, Sound, Sign In, Level and Suspects and Clues no longer hit on alpha 255 only.
- **Self-test.** 16 *Jinx* lines change, each a click point that moves left onto a soft edge: the Sound scene's vase, and Suspects and Clues' vase and six clues. No screen MD5 changes.

**Gen 2 (WP-165, 2026-12-19): a sprite with no mouse region blocks.**

- **The rule** ([format](formats/mmfw-scripts.md#the-mouse)): the game asks sprites from the top layer down, and one that hits with no region answers with nothing (`0x412A40`), so no button under it hears the click.
- **In the engine.** A button scene's extra picture carries `Layered::blocks`, set by the game's sprite class, and `MmfwButtonScene::hitTest()` honours it in every scene; the Diary's `_layersBlock` is gone. Quit's animation, the Diary's pages and Sign In's letters and bar block; the Sound scene's knobs and a clue's text don't. `MmfwRoom::hitTest()` asks only regions, since every sprite it draws while it takes clicks has one or never hits.
- **Self-test.** No line changes in any title.

**Gen 2 (WP-167, 2026-12-20): the Servants Chamber, scene 18, and `GenericScene`.**

- **The room scene** ([format](formats/mmfw-scripts.md#the-servants-chamber)). `runGameCenterScene` is now `runRoomScene`, which runs the Game Center and any built `GenericScene`; `findGenericRoom` reads scene 18's flag 78 and the application's `0x2C` (with Daphne, 821) or `0x30` (without, 838), as case `0x402BA3` does. Scene 18 is the one `GenericScene` built; the 27 others stay unbuilt.
- **Ops 17, 18 and 19** change the room's idle sequences, the list tag 17 fills: 17 adds an ID (and warns when the room's sets haven't it, adding it anyway, as the game does), 18 takes the first equal one out (and warns and does nothing when there is none, the game's index −1 case), 19 empties it.
- **The snack** sets flag 5 in the Game Center only (`0x44DEC0`); a `GenericScene`'s is `0x438260` alone. **The exit** to the Pyramid Interior, scene 16, plays its sequence, then the main menu comes back with the player signed in (D2), as the Game Center's unbuilt exits do.
- **Console** (D1). `scene_go <scene> [<from>]` opens a built room scene from an open room, as if arriving from `<from>` (16 by default); `item_give <item>` gives an item as op 7 does, so 2 with 5 held makes the rubbing, 6.
- **Self-test.** At `resource` level 3, a `generic scene` line for each of the 28 `GenericScene`s; each equals the probe's `generic.csv` row. At `graphics` level 3, the Servants Chamber's pass (`servants chamber pass`), after WP-163's lines. No earlier line changes; *Jinx* gains 1,984.

**Gen 2 (WP-168, 2026-12-20): the Town, scene 21, op 6 and the clickables' chance.**

- **Scene 21** ([format](formats/mmfw-scripts.md#the-town)). `findGenericRoom` gains a row with no flag: the application's `0x04`, 538 `theTownCommonInfo`, as case `0x402984` reads it. The Game Center's left exit, the one with no snack gate, now opens it, and its exit back to 12 plays its sequence, then the Game Center's entrance from 21.
- **Op 6** (`0x440740`) sends the room's animation object with that ID to the next step's label, as `0x4064C0` does, and goes on without waiting. An ID the room hasn't warns, naming the sequence, and does nothing. `MmfwSequenceHost::playObjectLabel()` is the host's hook.
- **The chance** ([format](formats/mmfw-scripts.md#the-clickables-chance)). A clickable with tag 7 plays tag 7's sequence when the room's draw, 0 to 100, is under the chance for the player's level: `theCommonApplicationData`'s offsets 4, 8 and 12 (5, 10 and 20 in *Jinx*), as `0x43C650` and `0x43CFE0` read them. Otherwise it plays its next label. A tag 7 the room's sets haven't warns, naming the room, and the click plays its label.
- **The other exits** (D2), to 19, 22 and 24, play their sequences, then the main menu comes back with the player signed in, as the Game Center's unbuilt exits do.
- **Self-test.** At `resource` level 3, a `chance` line for each `CommonApplicationData`, equal to the probe's. At `graphics` level 3, the Town's pass (`town pass`), after the Servants Chamber's; `MmfwRoom::forceNextDraw()` forces one draw at a time. The Game Center pass's D1 line, the pre-flight's F8, says scene 21 is built; no other earlier line changes, and *Jinx* gains 3,954.

**Gen 2 (WP-169, 2026-12-22): the Pizzeria, scene 24, and the room by the player's items.**

- **Scene 24** ([format](formats/mmfw-scripts.md#the-pizzeria)). `findGenericRoom`'s rows gain two items: either held, the row's set field, as case `0x402D69` asks `0x430EF0` for 0, then 1. Neither, the application's `0x48`, the room without the Turnbuckles; item 0 or 1, `0x44`, the room with them. It asks as the scene opens, before the room's startup pool may give the scarab. The Town's exit to 24 now opens it, and its exit to 21 goes back to the Town's entrance from 24.
- **The other exits**, to 25 and 26, the bottle game and the Redemption Game, play their sequences, then the main menu comes back with the player signed in (D1).
- **Two warnings.** Op 7 or 8 with an item the toolbar's `InventoryData` hasn't names the sequence, step and item, and gives or takes nothing; the game would read a picture past its list. Op 2 with a label the avatar's animation hasn't names the sequence, step, avatar and label; the animation ends, as in the game. `MmfwSequenceHost::hasItemData()` and `hasAvatarLabel()` are the host's hooks.
- **Self-test.** At `graphics` level 3, the Pizzeria's pass (`pizzeria pass`), after the Town's. The Town pass's D2 line for its exit to 24, the pre-flight's F9, says scene 24 is built; no other earlier line changes, and *Jinx* gains 3,727.

**Gen 2 (WP-170, 2026-12-28): the Pyramid Center and the Souvenir shop, scenes 14 and 13.**

- **The rooms** ([format](formats/mmfw-scripts.md#the-pyramid-center-and-the-souvenir-shop)). `findGenericRoom` gains two rows. Scene 14 is always the application's `0x10`. Scene 13 is `0x08`, the shop with Joseph, while flag 86 is clear, and `0x0C`, without them, once the flashlight is taken. The Game Center's exit to 14 opens it for a player who has eaten a snack there.
- **A scene that opens itself.** The flashlight's sequence, 317, ends with op 9 to scene 13 from scene 13. The room closes and opens again as the other one, whose startup pool gives the flashlight.
- **The exit to 15**, the Pyramid Entrance, plays its sequence, then the main menu comes back with the player signed in.
- **Two warnings**, as a room loads: a clickable whose animation hasn't one of its click labels, and a logic statement that waits for a click on a picture or animation the room doesn't place. The first still takes its turn and the second never holds, as in the game.
- **Self-test.** At `graphics` level 3, a pass over both scenes (`pyramid center pass`), after the Pizzeria's. No earlier line changes, and *Jinx* gains 5,227.

**Gen 2 (WP-171, 2026-12-30): the Pyramid Entrance, scene 15.**

- **The room** ([format](formats/mmfw-scripts.md#the-pyramid-entrance)). `findGenericRoom` gains a row: scene 15 is always the application's `0x14`. The Pyramid Center's exit to 15 opens it.
- **Its snack rule** (`0x4558C0`), for scene 15 only. Slot 18 holds the snacks the doorway still wants: 2, 3 or 4 by level. A snack eaten there takes one from it as well as from slot 0, and the toolbar shuts only once slot 18 is 0.
- **The exit to 16**, the Pyramid Interior, opens once slot 18 is 0. It plays its sequence, then the main menu comes back with the player signed in.
- **The console's `snack_give [<count>]`** gives Scooby Snacks in the open room, up to 99. In normal play they come from the Food Fight and the Redemption Game, and neither is built.
- **Two warnings**, as a room loads: a logic statement that waits for an exit the room doesn't have, and a scene in its exit sequences or first-time exits that no exit leads to.
- **Self-test.** At `graphics` level 3, a pass over the scene (`pyramid entrance pass`), after the Pyramid Center's. One earlier *Jinx* line changes: the Pyramid Center's pass now says scene 15 is built.
---

**Gen 2 (WP-172, 2026-12-31): the Pyramid Interior, scene 16.**

- **The room** ([format](formats/mmfw-scripts.md#the-pyramid-interior)). `findGenericRoom` gains a row: scene 16 is the application's `0x18`, or `0x1C` once flag 78 is set and Daphne is lost. The exits of the Pyramid Entrance and the Servants Chamber open it. Its torch sets the flag and opens the scene again.
- **Its exit to 20**, the King's Chamber, plays its sequence, then opens the chamber (since WP-174; until then the main menu came back with the player signed in).
- **A room's background is drawn at layer 0**, in every room, as the game does (`0x435650`). It was at 100, which is its cursor. The lit hall is a still picture at layer 1.
- **A hidden animation doesn't run**, and starts at label 1 when shown again (`0x406170`).
- **Of two exits on one layer**, the later record is asked first (`0x4103E0`). The strip that the exits to 15 and 18 share is 18's.
- **Two warnings**, as a room loads: a first-time entrance whose scene no entrance is from, and an exit or an op 9 whose scene the game's switch has no case for.
- **Self-test.** At `graphics` level 3, a pass over the scene (`pyramid interior pass`), after the Pyramid Entrance's. Of the earlier *Jinx* lines, 27 change: three now say scene 16 is built, and 24 are pictures the jade ushabti's sparkle no longer loads once it is hidden.

**Gen 2 (WP-173, 2026-12-31): labels played with the stop first.**

- **Two ways to a label** ([format](formats/mmfw-scripts.md#the-callers-of-0x4064f0)). `MmfwAnimPlayer::playLabel()` stops the animation's channels first, as `0x4064F0` does; `gotoLabel()` doesn't, as `0x4064C0`. In the room, an avatar's line, label and line's end use the first, and so do the snack box's 231 and 232 and the Mystery Machine's 226. Key 0 and the Mystery Machine's 227 and 229 use the second.
- **A label ends the avatar's line** (`0x441A10`), and a sequence that waited for that line goes on.
- **Its sprites stay until its first frame** when the room plays it, since the room may be drawn between the two.
- **Scooby's queue isn't built.** His class holds a line or a label until his rest label's key 1. The engine starts it at once, and stops first only for the 17 labels the game doesn't hold.
- **Self-test.** At `graphics` level 3, a pass in the Game Center (`label stop pass`), after the Pyramid Interior's. No earlier *Jinx* line changes.

**Gen 2 (WP-174, 2027-01-02): the King's Chamber and the chase, scenes 20 and 17.**

- **The rooms** ([format](formats/mmfw-scripts.md#the-kings-chamber-and-the-chase)). `findGenericRoom` gains two rows. Scene 20 is the application's `0x24`, or `0x28` once flag 78 is set and Daphne is lost. Scene 17 is always `0x20`. The Pyramid Interior's exit to 20 opens the chamber, and the chamber's exit to 17 the chase.
- **The chamber's own rules** (`0x44E020`), before the arrival: `MmfwRoom::applyKingsChamberRules()`, without Daphne only. While flag 12 is clear, picture 9, the moved sarcophagus, is hidden. Once Helmut has the ushabti, picture 8 is hidden, Helmut is taken out of the avatars, and the idle list keeps its first two sequences. The first time after that, flag 13 is set and sequence 96 plays in the arrival's place, with no pool, entrance or startup asked.
- **The chase** has no avatars, so its idle timer does nothing. Its exit is the whole still; it clears flag 78 and opens the Pyramid Interior with Daphne.
- **Two warnings**, as a room loads: a logic statement that waits for a click on an avatar the room doesn't place, and a picture, avatar or sequence that the chamber's rules name and it lacks. The engine does without; the game would crash on a missing picture.
- **Self-test.** At `graphics` level 3, a pass over both scenes (`kings chamber pass`), after the label stop pass. Three earlier *Jinx* lines change: the Pyramid Interior's pass now says scene 20 is built.

## 7. Video playback (Bink)

**Requirement:** Cutscenes play through ScummVM's built-in `Video::BinkDecoder`. The engine must not load `binkw32.dll` or otherwise depend on the original RAD runtime.

**Upstream reference:** `video/bink_decoder.h`, `video/video_decoder.h`.

**Acceptance criterion:** Every `BK.XXX` cutscene from *Showdown* plays start-to-end in ScummVM with correct audio sync and no fallback to external Bink runtime.

**Implementation notes:** WP-022 (2026-11-14).

- **The files.** Every Gen 1 movie is `BK.NNN` in the game folder, Bink `BIKi` at 640 × 480: 42 on Showdown, 56 on Phantom. `Video::BinkDecoder` decodes all of them, and the disc's `binkw32.dll` is never loaded.
- **`TerraglyphEngine::playMovie()`** (`engines/terraglyph/movie.cpp`) plays one blocking, as the original's main loop does.
  - It opens the file, sets the output to the screen's RGB565 with `setOutputPixelFormat()`, and plays the movie's sound on `kSFXSoundType`.
  - It copies each frame when `needsUpdate()` says so, and ends at `endOfVideo()`, on quit, or on a skip.
  - The engine's own sounds stop first, as the original's do.
- **Skipping** follows the original's rule: never on the first viewing, unless the `abort_movies` config key (the original's `AbortMovies`) is on. Escape, Space and the mouse buttons skip. The original reads two DirectInput slots whose keys weren't traced, so the keys are a stand-in.
- **Testing aids.** The console's `movie <id>` and a `start_movie` config key play a movie, like `start_room`.
- **Damaged files.** A movie whose Bink header (the file size less 8, at offset 4) disagrees with the file is refused with a warning, and the room loads. A truncated file hung the decoder inside a call, so the check runs before the decoder opens the file. A movie that runs 2 s past its length is stopped too.
- **Checks.** Every movie's frame count, size and length match `ffprobe`, and its first, middle and last frames match `ffmpeg`'s decode in mean colour.

---

## 8. Save / load

**Requirement:** Either implement save/load via ScummVM's `Engine::saveGameState` / `Engine::loadGameState` overrides **and** declare the relevant `MetaEngineFeature` flags consistently in `MetaEngine::hasFeature()`, or explicitly return `false` for those flags and verify the ScummVM GUI correctly hides save/load options. The two must agree — overriding `saveGameState` without also returning `true` from `hasFeature(kSupportsSavingDuringRuntime)` silently breaks the GUI. If the original engine has a save format, prefer reading it for compatibility; if not, document a clean ScummVM-native save format.

**Upstream reference:** `engines/engine.h` (save/load virtuals), `engines/metaengine.h` (`MetaEngineFeature::kSupportsSavingDuringRuntime`, `kSupportsListSaves`, etc.), `common/savefile.h`.

**Acceptance criterion:** Either (a) save/load works through ScummVM's standard dialogs and a state saved before a room transition restores correctly after engine restart, or (b) the engine returns `MetaEngineFeature` flags indicating no save support, and the ScummVM GUI correctly hides save/load options.

**Implementation notes:** WP-026 (2026-11-14). The original has no slots. It keeps one profile per player, an INI `<name>.sav` it writes as it plays ([scooby-exe](formats/scooby-exe.md#the-player-profile-wp-026)). A ScummVM save holds that profile's text, so the format is the original's.

- **Writing** (`engines/terraglyph/profile.cpp`). `saveGameStream()` builds the profile: `Game` (`StartRoom`, `MovieHistory0`–`74`, `Suspect0`–`4`), `Exits`, `Clickables` and `Inventory`, by the original's rules. The stream holds a magic `SCBY`, a version, and the INI text.
- **Reading.** `loadGameStream()` reads it back by the original's rules, then shows `StartRoom`. Keys the engine doesn't model yet, such as the story's flags, are kept as read, so they survive a save. An original `.sav` reads the same way.
- **Flags.** The metaengine declares `kSupportsListSaves`, `kSupportsDeleteSave`, `kSupportsLoadingDuringStartup` and `kSavesUseExtendedFormat` with meta info, thumbnails, dates and play time. The engine declares `kSupportsLoadingDuringRuntime` and `kSupportsSavingDuringRuntime`. Saving waits while a scene or an exit plays.
- **The console's `profile`** prints the profile a save would hold.

---

## 9. Debug channels

**Requirement:** Declare debug channels as a `DebugChannelDef` table returned from `MetaEngineDetection::getDebugChannels()`; the engine framework registers them. (At the pin, engines no longer call `DebugMan.addDebugChannel()` directly. That was this section's original wording.) Use `debugC(level, channel, ...)` for diagnostic output. No `printf`, no `fprintf(stderr, ...)`, no `std::cout`.

**Upstream reference:** `common/debug.h`, `common/debug-channels.h`.

**Acceptance criterion:** At minimum these channels exist: `resource` (file loading), `graphics` (rendering), `audio` (mixer routing), `script` (`object.ini` interpretation), `input` (event handling). `scummvm --debugflags=resource terraglyph:showdown` produces meaningful output.

**Implementation notes:** WP-010 (2026-11-13). The channels are declared in `engines/terraglyph/detection.h` (enum) and `detection.cpp` (table). WP-001 used the same names as Ghidra label prefixes ([`wp001-labels.txt`](../tools/ghidra-scripts/wp001-labels.txt)).

| Id | Enum | Name | Covers |
|---|---|---|---|
| 1 | `kDebugResource` | `resource` | Archive and file loading (`TGIFILE.ART`, `.dat`, `MMFW`) |
| 2 | `kDebugGraphics` | `graphics` | Cel decoding and rendering |
| 3 | `kDebugAudio` | `audio` | Mixer routing and sound archives |
| 4 | `kDebugScript` | `script` | `object.ini` and room logic |
| 5 | `kDebugInput` | `input` | Event handling, hit tests |

At the pin, channel values are ids starting at 1, not bit masks.

**Live tests (WP-024, 2026-11-14).** A `test_script` key in the game's config domain plays input inside the engine, without the host's mouse. It holds steps separated by `;`:

- `move x y` and `click x y` go through the same handler as real mouse events;
- `wait ms` pauses the script;
- `shot name` saves the screen as `name.bmp` in the `test_shots` folder;
- `quit` ends the game.

With `start_room` and `start_items`, it runs a live test minimized, so it doesn't take over the mouse of a machine in use.

**Debug tools (WP-130, WP-131, 2026-11-30).** The debug console, the `test_script` debug verbs (`room`, `game`, `give`, `take`, `clue`, `hits`) and an ImGui panel behind ScummVM's common `imgui` channel all set state through one set of operations over the engine's own setters, each logging a `Debug:` line on `script`. A hit overlay tints what `hitTest()` reaches by sprite kind. How to use them: [The engine's debug tools](reference/debug-tools.md).

---

## 10. Build system integration

**Requirement:** Three files in `engines/terraglyph/` participate in ScummVM's build:

- `module.mk` — make rules listing every `.o` the engine produces; must include both `detection.cpp` and the engine sources as separate compilation units
- `configure.engine` — engine declaration (name, optional dependencies, default state). For a fresh `ADGF_TESTING` engine, default state should be **disabled** — users opt in explicitly. Flipping to default-enabled is a later change once the engine has shipped at least one stable release.
- `POTFILES` — lists source files that contain user-visible translatable strings (e.g. `metaengine.cpp`, `detection.cpp` if they have `_("…")` calls). If the engine has no translatable strings at all (likely for English-only edutainment titles), `POTFILES` can be an empty file or omitted; do not invent placeholder entries.

**Detection/engine split requirement:** Detection code (`MetaEngineDetection`) must live in `detection.cpp` and be linked independently from the engine code (`TerraglyphEngine`). This is mandatory in current ScummVM — the detection plugin loads without the full engine at game-scan time. Do not put engine logic in `detection.cpp` and do not put detection table data in `scooby.cpp`.

**Upstream reference:** any existing engine's `module.mk` (e.g. `engines/sci/module.mk`), `configure.engine`. ScummVM's `configure` script picks these up automatically when the directory exists.

**Acceptance criterion:** `./configure --enable-engine=terraglyph && make` produces a `scummvm` binary that includes the engine. `./configure --disable-engine=terraglyph && make` produces one that omits it cleanly. No platform-specific build hacks.

**Implementation notes:** WP-010 (2026-11-13), at the pin, with MSYS2 UCRT64 (g++ 16.2.0, SDL2 2.32.10, GNU Make 4.4.1). The toolchain is chosen for Phase 2–5. Both builds ran out of tree:

- `configure --disable-all-engines --enable-engine=terraglyph && make -j32`: configure lists only `TerraGlyph` as builtin, and the four `engines/terraglyph/*.o` compile with no warnings. `scummvm.exe --list-engines` shows `terraglyph`, and `--list-debugflags=terraglyph` shows the five §9 channels.
- `configure --disable-engine=terraglyph && make -j32` (the default engine set, 38 minutes): configure lists terraglyph under "Engines Skipped". `scummvm.exe --list-engines` lists 97 engines without it. Only `engines/terraglyph/detection.o` is compiled, because at the pin configure builds detection for every engine by default ("building detection features for all engines... yes"). That is the detection/engine split working: detection compiles and links without `scooby.o`, `console.o` or `metaengine.o`.

`configure.engine` is `add_engine terraglyph "TerraGlyph" no "" "" "highres 16bit" ""`: off by default, and it needs the 640 × 480 and 16-bit features. `module.mk` puts `scooby.o`, `console.o` and `metaengine.o` in `MODULE_OBJS` and `detection.o` in `DETECT_OBJS`. There is no `POTFILES` because there are no translatable strings yet.

---

## 11. Code style and licensing

**Requirement:** Code conforms to ScummVM's house style — based on broadly the Linux kernel style with ScummVM-specific deviations (tabs for indentation, K&R braces, specific naming conventions, no exceptions). Every source file carries the GPL-3.0-or-later header used elsewhere in the tree.

**Upstream reference:** [ScummVM Code Formatting Conventions](https://wiki.scummvm.org/index.php/Code_Formatting_Conventions); license header on any existing engine source file.

**Acceptance criterion:** Files pass ScummVM's `devtools/code_check.sh` (or whatever the current lint script is at the pinned commit) with zero warnings. License headers present on every `.cpp`/`.h` produced by the engine.

**Implementation notes:** *TBD. Add a local pre-commit hook running ScummVM's lint to catch drift early.*

---

## 12. Upstream PR checklist

The PR submitted to `scummvm/scummvm` (Phase 5 deliverable) must satisfy:

- [ ] Engine declared `ADGF_TESTING` (not stable) for initial merge
- [ ] Detection code (`MetaEngineDetection`) is in `detection.cpp`, separate from engine code — confirmed by building detection-only
- [ ] All acceptance gates from "Acceptance gates (TL;DR)" above pass
- [ ] ScummVM wiki page exists at `https://wiki.scummvm.org/index.php/Scooby` describing: supported titles, known limitations, game-data file list, save-state support status
- [ ] Required game data files documented (so players know what to point ScummVM at)
- [ ] MD5 hashes recorded for every detected variant
- [ ] Commit messages follow ScummVM's convention (`TERRAGLYPH: <subsystem>: <description>`)
- [ ] No copyrighted game data, no decoded asset blobs, no `binkw32.dll` in the PR
- [ ] Engine builds on the three reference platforms (Win/macOS/Linux) in ScummVM's CI
- [ ] Complies with upstream's [`AI-GUIDELINES.md`](https://github.com/scummvm/scummvm/blob/master/AI-GUIDELINES.md) (present at the pin; recorded 2026-11-13, WP-010). It requires:
  - AI assistance disclosed in the PR description;
  - no AI (co-)authorship of code;
  - commit and PR messages written by a human;
  - for a whole-engine submission, a human primary maintainer who joins the team and can maintain the engine without AI.

  `.github/workflows/check-commit-authors.yml` closes any PR whose commits carry a `Co-Authored-By:` trailer naming Claude, Copilot, Cursor or Codex. The fork's scaffold commits carry one. How this project meets the policy is an open decision for Jeff, not settled here.

---

## References

- [ScummVM HOWTO: Add a New Engine](https://wiki.scummvm.org/index.php?title=HOWTO-Add_a_new_engine)
- [ScummVM Code Contribution Guidelines](https://wiki.scummvm.org/index.php/Code_Contribution_Guidelines)
- [ScummVM Code Formatting Conventions](https://wiki.scummvm.org/index.php/Code_Formatting_Conventions)
- [ScummVM BOLT engine](https://wiki.scummvm.org/index.php/BOLT) — recent newly contributed engine
- [beholdnec/scummvm-funhouse](https://github.com/beholdnec/scummvm-funhouse) — BOLT development fork (model to follow)
- Vision doc: [`docs/01-VISION.md`](01-VISION.md) — high-altitude principles
- Format specs: [`docs/formats/tgifile-art.md`](formats/tgifile-art.md), [`docs/formats/audio-archives.md`](formats/audio-archives.md), [`docs/formats/scooby-exe.md`](formats/scooby-exe.md)
