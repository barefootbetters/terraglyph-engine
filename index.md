---
layout: home
title: Scooby-Doo ScummVM Engine
---

# Scooby-Doo ScummVM Engine

![The Mystery Inc. gang: Fred, Velma, Daphne, Shaggy, and Scooby-Doo](docs/assets/scooby-gang.png "width=320px")

Reverse-engineering project to run [The Learning Company's *Scooby-Doo* CD-ROM adventure games](https://www.mobygames.com/game/scooby-doo-showdown-in-ghost-town/) (2000–2003) in [ScummVM](https://www.scummvm.org/).

***Showdown in Ghost Town* is playable in preview; *Phantom of the Knight* is in development.** Format research (Phase 1) is complete, and the engine ships as a [ScummVM fork](docs/reference/why-forked-scummvm).

---

## Progress

| Component | Status |
|---|---|
| `TGIFILE.ART` index | ✅ Decoded ([WP-002](docs/formats/tgifile-art)) — 69 scene descriptors + 453 object descriptors |
| `TGIFILE.ART` payload | ✅ Decoded ([WP-002](docs/formats/tgifile-art)) — RGB565 run-length "cels"; every image extracts |
| Audio `.dat` header | ✅ Confirmed — shared 12-byte header; entry counts known |
| Audio index + codec | ✅ Decoded ([WP-004](docs/formats/audio-archives)) — index at `index_offset`; uncompressed PCM |
| `BK.XXX` Bink video | ✅ Handled by ScummVM's built-in decoder |
| `object.ini` | ✅ Plain INI — 1,405 lines of game object definitions |
| `Scooby.eng` | ✅ Plain-text string table |
| `Scooby.exe` | 🚧 Two tracks — focused Ghidra ([WP-001](docs/work-packets/WP-001-ghidra-session)) + decompdecomp on Case File #1 ([WP-011](docs/work-packets/WP-011-casefile-decompdecomp)) |
| Case File #1 executable (decompdecomp) | 🚧 Access received; executable identity confirmed with the collaborator's copy; local build and capped trial next ([WP-011](docs/work-packets/WP-011-casefile-decompdecomp)) |

Executable analysis now has two complementary tracks: focused Ghidra work on Showdown's `Scooby.exe`, and a decompdecomp-assisted, cooperative decompilation of the Case File #1 executable with an outside collaborator. Progress figures from that collaboration are collaborator-reported and preliminary until reproduced here. Case File #1's place in the lineage rests on string, RTTI and source-path evidence; Case File #2 runs a different engine (WP-005). All five titles' executables are Visual C++ 6.0 builds (corrected 2026-11-14 from an earlier Visual C++ 5.0 reading).

---

## Documentation

- [Project Vision](docs/01-VISION) — goals, target games, feasibility, development phases
- [ScummVM Integration Contract](docs/02-SCUMMVM-INTEGRATION) — API surface, acceptance gates, PR checklist
- [TGIFILE.ART Format Spec](docs/formats/tgifile-art) — graphics archive reverse engineering
- [Audio Archives Spec](docs/formats/audio-archives) — Music / SFX / Voice .dat format
- [Scooby.exe Analysis Plan](docs/formats/scooby-exe) — Ghidra roadmap plus the decompdecomp track
- [Case File #1 decompdecomp Collaboration (WP-011)](docs/work-packets/WP-011-casefile-decompdecomp) — cooperative decompilation trial, evidence model, repository boundaries
- [Setting Up decompdecomp on Windows](docs/reference/decompdecomp-setup) — install, compiler, Ghidra, spend cap, local build check, joining the Case File #1 room
- [The Engine's Debug Tools](docs/reference/debug-tools) — the console, `test_script` verbs, the hit overlay and the ImGui panel
- [Installing ScummVM on the Raspberry Pi](docs/reference/scummvm-raspberry-pi) — the developer build of our fork, plus packaged installs
- [Hotspot Magnet Plan](docs/reference/hotspot-magnet-plan) — D-pad hotspot-to-hotspot navigation for TV remotes (planning)

---

## Target Games

| Title | Year | Engine |
|---|---|---|
| *Scooby-Doo! Showdown in Ghost Town* | 2000 | TerraGlyph — primary RE target |
| *Scooby-Doo! Phantom of the Knight* | 2001 | TerraGlyph |
| *Scooby-Doo! Jinx at the Sphinx* | 2001 | TerraGlyph |
| *Scooby-Doo! Case File #1* | 2002 | Same lineage — Gen 3 (ImageBuilder Software, inherited TerraGlyph code) |
| *Scooby-Doo! Case File #2* | 2003 | Different engine — excluded (shared with a *Powerpuff Girls* title; [WP-005](docs/work-packets/WP-005-engine-family-check)) |

---

## Source

Engine research: [barefootbetters/terraglyph-engine](https://github.com/barefootbetters/terraglyph-engine)  
ScummVM fork (Phase 2+): [barefootbetters/scummvm](https://github.com/barefootbetters/scummvm) — `engines/terraglyph/`
