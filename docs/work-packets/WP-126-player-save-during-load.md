---
layout: default
title: "WP-126: A player's save rewritten while it loads"
---

# WP-126: A player's save rewritten while it loads

**Status:** 🚧 In progress (2026-11-30).
**Phase:** 5 (polish & distribution)
**Depends on:** none. Found during [WP-118](WP-118-tv-dpad-gui-focus.md)'s
3 m check, but independent of its code.
**Companion EC:** none (inline checklist under Exit criteria)
**Pre-flight:** [pre-flight-WP-126-2026-11-30](../reference/pre-flight-WP-126-2026-11-30.md).
Required: the packet modifies `engines/terraglyph/**`.
**Targets generation(s):** Gen 1, both games (the save code is shared).
**Estimated effort:** Two hours, including the TV run.

---

## Goal

Loading a player's own save never crashes, whatever the bytes of the save.

## Background

- **Jeff, 2026-11-30**, on the TCL, build 26041040: "the game crashed on the
  smart tv after the sign in screen". He had turned on Showdown's hotspots in
  Game Options just before.
- **The crash** (the TV's crash log): `Assertion failure: 'newPos >= 0' in
  common/compression/zlib.cpp:278 (virtual bool
  Common::GZipReadStream::seek(int64, int))`, on the engine thread. The
  backtrace stops at the assert.
- **The timing** (the app's own log, and `stat` of the save):
  - Showdown's slot 3 (the player STEST) was written at 09:38:32.217.
  - The assertion fired at 09:38:32.223, 6 ms later.
- **The three saves are sound:** each decompresses, and its trailer points
  at the `SVMC` extended header that follows the profile text.

## What the code does

1. Signing in as an existing player loads their save:
   `TerraglyphEngine::loadGameState()` signs them in (`_playerSlot`), then
   calls `Engine::loadGameState()`.
2. `Engine::loadGameState()` opens the slot for reading and calls
   `loadGameStream()`. That calls `loadProfile()`, which shows the profile's
   start room (`showRoom()`), all inside the load.
3. The room's entry writes the signed-in player's profile when it isn't a
   menu room (`terraglyph.cpp`, "The signed-in player's profile is written as
   each game room starts"). That rewrites the very slot the load has open.
4. Back in `Engine::loadGameState()`, `MetaEngine::readSavegameHeader()`
   seeks 4 bytes back from the end, using the size the old file's gzip
   trailer gave. It reads the header offset from the rewritten bytes into an
   `int` and seeks there. A word with its top bit set is negative, passes the
   sanity check (`headerOffset >= pos`), and trips the assert.

Whether it crashes depends on the bytes, which is why it took until now:
- **The TV:** it crashed.
- **Windows:** the same three saves, the same settings and `--save-slot=3`
  loaded and rewrote slot 3 without a crash.

Hotspots don't take part: TerraGlyph supplies no hotspot positions. The
same path runs from any load of a player's own save: Sign In, the launcher's
Load, and the in-game menu's Load.

## Scope

### In scope

1. While a save loads, the room it starts in doesn't write the player's
   profile. The save already holds that state. The next room the player
   enters writes it as before.
2. A debug line says when the write is skipped.

### Out of scope

- `MetaEngine::readSavegameHeader()`'s signed `int` and the gzip stream's
  assert: upstream code, and correct for a file that doesn't change under
  them.
- When the original writes `<name>.sav` (still untraced, as the comment
  says).

## Exit criteria

1. [ ] The change builds under GCC (Windows, MSYS2 UCRT64) and clang
   (Android) with no warnings in `engines/terraglyph/`.
2. [ ] On Windows, loading slot 3 (STEST) from the TV's saves logs the skipped
   write and leaves the file untouched; entering the next game room writes
   it.
3. [ ] On the TCL, signing in as STEST with hotspots on, as Jeff did, no
   longer crashes, and slot 3 isn't rewritten by the load.
4. [ ] A new player's first game room still writes their save.

## Result

*(After the run.)*
