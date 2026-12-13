# Scooby-Doo ScummVM Engine

**Makes The Learning Company's classic *Scooby-Doo* CD-ROM adventures
playable again on a modern computer.**

In 2000 you could buy *Scooby-Doo! Showdown in Ghost Town* on CD, put the
disc in your Windows PC, and play. More than twenty-five years later you may
still own that disc — but the computer it was built for is gone. Modern
machines often have no optical drive, the game was written for an old Windows
runtime, and no engine still ships that can run it.

**The game survived. The computer it depended on didn't** — and if you no
longer have the disc, there may be nowhere left to buy another copy.

> **Owning an old game shouldn't require owning an old computer. And wanting
> to buy an old game shouldn't lead to a dead end.**

This project rebuilds the missing piece: a new [ScummVM](https://www.scummvm.org/)
engine that reads the original game data directly and plays these titles on
hardware people actually own today.

## The broken path, and the fix

In 2000 the path was simple:

> See the game → Buy the CD → Put it in your PC → Play

More than twenty-five years later, every part of that path can break:

- **Still have your original CD?** Your computer may have no optical drive,
  and the game was built for a long-gone generation of Windows.
- **Bought it years ago but lost or damaged the disc?** There may be no
  current digital edition where you can simply buy another copy.
- **Discovering it for the first time?** You may be glad to pay for it, and
  still find no authorized storefront offering a new one.

It comes down to one reasonable consumer question — *I want to play; can I get
the game?* — and the branches end very differently:

```mermaid
flowchart TD
    A["I want to play a classic<br/>Scooby-Doo PC game"]

    A --> B{"Do I have<br/>the game?"}

    B -->|"No / Lost CD"| C["❌ UNABLE TO BUY AUTHORIZED COPY<br/>No authorized digital<br/>distribution available"]
    B -->|"Buy used copy"| D["⚠️ COMMERCIAL DEAD END<br/>A used sale sends no new-sale revenue<br/>to the current rights holder, and funds<br/>no market for future releases"]
    B -->|"Yes — original CD"| E{"Can my computer<br/>read the CD?"}

    E -->|"No optical drive"| F["❌ DEAD END<br/>I own the game,<br/>but can't read the disc"]
    E -->|"Another computer<br/>or external drive"| G["Extract / preserve<br/>game data or ISO"]

    G --> H["Original Windows<br/>runtime is obsolete"]
    H --> I["SCOOBY ENGINE<br/>+ ScummVM"]
    I --> J["Modern computer<br/>or TV device"]
    J --> K["✅ PLAY"]

    style C fill:#b71c1c,color:#fff,stroke:#7f0000,stroke-width:4px
    style D fill:#7f0000,color:#fff,stroke:#4a0000,stroke-width:4px
    style F fill:#b71c1c,color:#fff,stroke:#7f0000,stroke-width:4px
    style H fill:#d97706,color:#fff,stroke:#92400e,stroke-width:3px
    style I fill:#1565c0,color:#fff,stroke:#0d47a1,stroke-width:3px
    style K fill:#2e7d32,color:#fff,stroke:#1b5e20,stroke-width:3px
```

**The whole original path is breaking down.** In 2000 it was simple —
*Buy CD → Insert CD → Play.* Today, even a player who still owns the original
CD may no longer have a computer that can read it: they have to find another
machine or an external optical drive, preserve the disc data, and only then
face the obsolete Windows runtime. The optical media itself has become part of
the problem — owning the CD is no longer the same as having usable game data.
And the runtime obsolescence isn't guesswork: the original `Scooby.exe` is a
DirectX 7 program whose own error strings name DirectDraw, DirectSound, and
CD-ROM access as hard requirements ([Scooby.exe format spec](docs/formats/scooby-exe.md))
— the exact interfaces that bound the game to a PC environment now gone.

Lose the CD and it gets worse: there is no current authorized digital edition
to simply buy again. A used copy can replace the physical disc, but it
generates no new retail sale for the current commercial rightsholders and
builds no market that could support future releases.

**This project fixes the compatibility problem; it doesn't make the whole
broken ecosystem disappear.** Once game data you're entitled to reaches the
engine — extracted from your own disc, or a legally obtained ISO — the old
Windows computer is no longer needed. Graphics, audio, and the Bink cutscenes
play through ScummVM with no original runtime and nothing extra to install, on
Windows, macOS, Linux, the Raspberry Pi, and TV boxes. Authorized digital
distribution would fix the purchase problem. Both are needed to restore what
players actually want: **Buy → Play.**

**The technical path can be repaired. The retail path is still broken.**

## The larger goal

The long-term goal is to close the **commercial** half too — to restore the
whole experience players once had: **discover a game, obtain it legitimately,
and play it**, without needing obsolete hardware or a decades-old operating
system.

> **See it → Want it → Buy it → Play it**

Preservation keeps these games from disappearing. This engine makes them
playable again. An authorized digital edition could one day make them
available to buy again. The first two are underway here; the third is a
direction, not a promise.

The point isn't a single old Scooby game running — it's a working commercial
loop where authorized sales actually reach the rightsholders and demonstrate
demand, so a successful release can justify bringing the next game back too.

***Showdown in Ghost Town* and *Phantom of the Knight* are playable in preview; *Jinx at the Sphinx* is in development.** · [Progress site →][pages]

[mobygames]: https://www.mobygames.com/game/scooby-doo-showdown-in-ghost-town/
[pages]: https://github.barefootbetters.com/terraglyph-engine/

- ▶ **Play it** — [Download & build instructions](docs/reference/download-and-install.md)
- 📸 **See it** — [Screenshots gallery](https://github.com/barefootbetters/terraglyph-engine/wiki/Screenshots) (every room, captured from our engine running)
- 🗺 **Screen map** — [room navigation map](https://github.com/barefootbetters/terraglyph-engine/wiki/Screenshots#screen-map) built from the engine's real exits
- 📋 **What works** — [Engine status & supported titles](docs/reference/scummvm-wiki-scooby.md)
- 🍴 **Why a fork** — [Why the engine is a ScummVM fork](docs/reference/why-forked-scummvm.md)

---

## Target games

These games came from
[The Learning Company's *Scooby-Doo* CD-ROM line][mobygames] (2000–2003).

| Title | Year | Developer | Status |
|---|---|---|---|
| *Scooby-Doo! Showdown in Ghost Town* | 2000 | TerraGlyph | ✅ Playable (preview, `ADGF_TESTING`) — complete, start to credits |
| *Scooby-Doo! Phantom of the Knight* | 2001 | TerraGlyph | ✅ Playable (preview, `ADGF_TESTING`) — complete, start to credits, with save and load |
| *Scooby-Doo! Jinx at the Sphinx* | 2001 | TerraGlyph | 🚧 In development (Gen 2, `ADGF_UNSTABLE`) — archives, pictures, sounds and scripts read; starts to a working main menu |
| *Scooby-Doo! Case File #1: The Glowing Bug Man* | 2002 | ImageBuilder Software | 🔎 Detected only (Gen 3, inherited TerraGlyph code) |
| *Scooby-Doo! Case File #2: The Scary Stone Dragon* | 2003 | Unknown | ❌ Excluded: a different engine, shared with a *Powerpuff Girls* title (WP-005) |

Per-title status moves as the work does; the
[status page](docs/reference/scummvm-wiki-scooby.md) is the live, authoritative version.

---

## Status

*Showdown in Ghost Town* and *Phantom of the Knight* are ported end to end and
reach the end credits on a testing build. *Jinx at the Sphinx*, the first
generation-2 title, reads its `MMFW` archives and starts to its main menu.
The engine reads the original discs directly — graphics, audio and the Bink
cutscenes all play through ScummVM, with no original runtime required — and it is
distributed as a **fork** of ScummVM rather than upstreamed
([why](docs/reference/why-forked-scummvm.md)).

Rather than restate a snapshot that goes stale, this README points to the live
sources:

- **Play / build it** — [Download & Install](docs/reference/download-and-install.md)
- **What works, per title, and the data files each game needs** — [status page](docs/reference/scummvm-wiki-scooby.md)
- **Where the work is right now** — the [progress site][pages] and the
  [work index](docs/work-packets/WORK_INDEX.md)

---

## What lives here

This repo holds the **research, docs and tooling**. The **engine code** lives in
the ScummVM fork at [barefootbetters/scummvm](https://github.com/barefootbetters/scummvm)
under `engines/terraglyph/` (branch `scooby-engine`, which carries the engine
alone).

The Google TV app built on the engine, **Barefoot Betters Classics**, is its own
product: its code is on the fork's `classics` branch, and its planning and
work packets are in a separate private repo. This repo keeps the engine and the
TV app's finished work packets as history
([WP-144](docs/work-packets/WP-144-classics-split.md)).

```
docs/               Research, specs, and the work-packet governance
  01-VISION.md      Project vision, phases, scope
  02-SCUMMVM-INTEGRATION.md  ScummVM API contract + acceptance gates
  formats/          Reverse-engineered file-format specs (art, audio, exe)
  work-packets/     Units of work (WP-NNN) + the work index
  reference/        Install guide, status page, build notes, decisions
tools/              Python format-probing / extraction + fork helpers (PowerShell)
```

---

## How it works

Most engine reverse-engineering starts from fully opaque binaries. These games
turned out to be unusually well-structured: `object.ini` (every interactive
object, exit, and cursor as plain INI text) and `Scooby.eng` (a plain-text
string table) ship human-readable, and the `BK.XXX` cutscenes are Bink video,
which ScummVM already decodes. The real reverse-engineering was the proprietary
`TGIFILE.ART` graphics archive and the `.dat` audio containers — both now
decoded ([art](docs/formats/tgifile-art.md), [audio](docs/formats/audio-archives.md)).

### Development phases

- Phase 1 — Format Research ✅
- Phase 2 — ScummVM Engine Scaffold ✅
- Phase 3 — Resource Loading ✅
- Phase 4 — Game Logic — ✅ *Showdown* · ✅ *Phantom* · 🚧 *Jinx*
- Phase 5 — Polish & distribution (as a fork) — *Showdown* and *Phantom* closeouts complete

See [docs/01-VISION.md](docs/01-VISION.md) for full phase exit criteria, and
[Why the engine is a ScummVM fork](docs/reference/why-forked-scummvm.md) for the
distribution decision.

---

## Legal

Reverse engineering for interoperability is lawful under 17 U.S.C. § 107
and EU Software Directive 2009/24/EC Article 6. ScummVM has operated under
this framework since 2001. No copyrighted game data is included here.
Players supply their own discs or legally obtained ISOs.

---

## Contributing

This is a personal research project. The engine scaffold exists and the Gen 1
titles are playable, but it isn't taking general code contributions yet.
Reverse-engineering collaboration is by arrangement — the Case File #1
executable work in [WP-011](docs/work-packets/WP-011-casefile-decompdecomp.md)
is one example. Build or gameplay problems go on the
[fork's issue tracker](https://github.com/barefootbetters/scummvm/issues).
