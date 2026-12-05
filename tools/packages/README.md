# Runtime file lists (Gen 1 game-data packages)

One JSON list per game edition: the files the TerraGlyph engine needs at
runtime, each with its name as on the disc, its size and its SHA-256. The
lists hold **hashes only**. The game files themselves never enter git.

| List | Edition | Files | Bytes | Source image (SHA-256) |
|---|---|---|---|---|
| [`showdown-en-aug2001.json`](showdown-en-aug2001.json) | *Showdown in Ghost Town*, English, Aug 2001 (v1.2) | 48 | 556,351,281 | `Scooby Doo Showdown in Ghost Town.iso` (`698caea4…`) |
| [`phantomknight-en.json`](phantomknight-en.json) | *Phantom of the Knight*, English | 62 | 540,771,169 | `Scooby Doo Phantom of the Knight.iso` (`e70345a3…`) |

The rule (the [ISO-free feasibility study, §D](../../docs/reference/iso-free-execution-feasibility-2026-11-28.md#d-resource-dependency-findings-gen-1)):
`Scooby.exe`, `TGIFILE.ART`, `object.ini`, `Sfx.dat`, `Voice.dat`,
`Music.dat` and every `BK.NNN` movie from the disc's `scooby\` folder. Not
`Scooby.eng` or `binkw32.dll` (the engine never opens them), and nothing from
the disc root (`INSTALL\`, `AOL\`, `messagemate\`, the `*.cd` marker).

**Make a list** from a mounted disc (read-only):

```powershell
./tools/New-RuntimeFileList.ps1 -Source H:\ -Id showdown-en-aug2001 -Title 'Scooby-Doo! Showdown in Ghost Town (English, Aug 2001)' -Image 'C:\pcloud\scooby-engine\Scooby Doo Showdown in Ghost Town.iso'
```

It stops on any file in `scooby\` the rule doesn't name, and the same disc
always gives the same bytes.

Each list also names the ScummVM `engineid` and `gameid` the package detects
as (`terraglyph` and `showdown` or `phantomknight`). They go into the
manifest entry, where the test build uses them to show a game that isn't
installed in its library ([WP-145](../../docs/work-packets/WP-145-tv-get-tiles.md)).
`New-RuntimeFileList.ps1` doesn't write them; add them to a new list by hand.

**Build a package** from a list and a source folder (a mounted disc, its
`scooby\` folder, or an extracted copy):

```powershell
./tools/New-GamePackage.ps1 -List tools/packages/showdown-en-aug2001.json -Source H:\
```

It refuses on a missing file or a size or SHA-256 mismatch, writes
`C:\pcloud\scooby-engine\packages\<id>-<version>.zip` (deflate, root
`scooby/`), re-checks the zip, and prints the [manifest](../../docs/reference/tv-package-manifest.md)
entry: `size`, `sha256` and `installedSize`. It won't write inside a git work
tree, and it uploads nothing. Built and verified in [WP-134](../../docs/work-packets/WP-134-gen1-runtime-packages.md).

A new edition (another pressing or language) is a new list with its own id,
not a new version. Re-check a list when the engine's detection or its use of
the disc files changes.
