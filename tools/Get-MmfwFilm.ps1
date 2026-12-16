<#
.SYNOPSIS
    Decode the films of TerraGlyph Gen 2 MMFW Films archives (.MMF) and hash
    each one (WP-161).

.DESCRIPTION
    Reads an archive's index and the films' type block, then runs every film
    from its first chunk to its last, and checks it:

      - the block's version (9), and its length against the first member;
      - the chunks: each starts with F789, has a known type, and stays inside
        the film; the first frame comes once, before any change; the end
        comes once, at the film's last byte; the times never go back;
      - the pictures: each LZO1X stream ends on its end marker after exactly
        the size the chunk gives, a change's runs end exactly there, and
        every pixel they draw lies inside the chunk's rectangles;
      - the sounds: each piece names a track the film has, each sound starts
        on the frame its first piece sits at and is ended before the film is,
        and none starts while the track's last one still plays;
      - the type block's scratch size is what the film's largest piece needs.

    For each archive it writes <archive>.films.csv beside it (or in -OutDir):

      Index, Name
      Frames      how many it shows
      Length      ms, when the end is due
      Tracks      the block's byte for each track, in hex
      Sounds      each sound, as <track>@<frame it starts on>
      Pictures    MD5 of every picture chunk's unpacked bytes, in order
      Last        MD5 of the last frame: 640 x 480 x 4 bytes, red, green,
                  blue, alpha, with normal alpha (255 is opaque; the archive
                  stores it inverted)
      Audio       MD5 of each track's samples, as signed 16-bit little-endian,
                  channels alternating, one after another

    The engine's level-3 film check hashes the same bytes, so its log is
    compared with these CSVs.

    The DPCM table is read from Jinx's Scooby.exe, not from the fork's table
    file, so the two check each other. The executable is checked by its
    SHA-256, because the address holds for that release only.

    Archives are game data and the CSVs quote their member names: keep both,
    and any PNG or WAV, local (tools/exes/ is gitignored).

    Layout: docs/formats/mmfw-films.md.

.PARAMETER Path
    .MMF archives, or folders whose *.MMF files are probed.

.PARAMETER Exe
    Jinx's Scooby.exe. Default: tools/exes/jinx/Scooby.exe.

.PARAMETER OutDir
    Where the CSVs go. Default: beside each archive.

.PARAMETER NoCsv
    Decode and summarize only.

.PARAMETER Name
    Decode only this film (the archive's own name for it, any case), print
    its facts, and write no CSV. Needs one archive that holds it.

.PARAMETER Frame
    With -Png: the frame to write, from 0. Default: the last.

.PARAMETER Png
    With -Name: also write a frame to this file.

.PARAMETER Track
    With -Wav: the track to write, from 0. Default: 0.

.PARAMETER Wav
    With -Name: also write a track to this file, each sound at its frame's
    time and silence between.

.EXAMPLE
    pwsh tools\Get-MmfwFilm.ps1 tools\exes\jinx

.EXAMPLE
    pwsh tools\Get-MmfwFilm.ps1 tools\exes\jinx -Name Intro_01c.flm -Frame 60 -Png $env:TEMP\film.png

.EXAMPLE
    pwsh tools\Get-MmfwFilm.ps1 tools\exes\jinx -Name Intro_02.flm -Track 3 -Wav $env:TEMP\music.wav

.NOTES
    Exit codes: 0 every film decoded, 1 at least one failed, 2 no archive,
    no such film, frame or track, or not the known Scooby.exe.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0, ValueFromRemainingArguments = $true)]
    [string[]]$Path,

    [string]$Exe = (Join-Path $PSScriptRoot 'exes\jinx\Scooby.exe'),

    [string]$OutDir,

    [switch]$NoCsv,

    [string]$Name,

    [int]$Frame = -1,

    [string]$Png,

    [int]$Track = 0,

    [string]$Wav
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if (($Png -or $Wav) -and -not $Name) {
    Write-Error '-Png and -Wav need -Name.' -ErrorAction Continue
    exit 2
}

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Security.Cryptography;
using System.Text;

namespace TerraGlyph161 {

public class FilmFault : Exception {
    public FilmFault(string message) : base(message) { }
}

// One sound of a track: the frame it starts on, when that is in ms, and its
// samples in the track.
public class Cue {
    public int Track, Frame, First, Count;
    public uint At;
}

public class Film {
    public int Index;
    public string Name;
    public byte Flags, Palette;
    public byte[] Tracks;    // one a track the film has
    public uint Scratch;     // the most one picture chunk needs
    public int Late, Rate;   // ms, and kbit/s
    public int Frames;
    public uint Length;      // ms
    public int Waits, Changes, Pieces;
    public List<Cue> Cues = new List<Cue>();
    public short[][] Samples;
    public string Pictures = "", Last = "", Fault = "";
    public string[] Audio = new string[0];
    public long SeeThrough; // pixels that aren't opaque

    public static int Hz(byte track) { return 11025 << (track & 3); }
    public static int Channels(byte track) { return (track & 8) != 0 ? 2 : 1; }
}

public class FilmArchive {
    const int HeaderSize = 0x24, NameSize = 32, PaletteSize = 1024;
    public const int Width = 640, Height = 480;
    const uint DpcmAddress = 0x4A5EB8;

    readonly byte[] _data;
    readonly int[] _offsets;
    readonly short[] _dpcm = new short[256];
    public readonly Film[] Films;

    int U16(int p) { return _data[p] << 8 | _data[p + 1]; }
    uint U32(int p) { return (uint)U16(p) << 16 | (uint)U16(p + 2); }
    static int S16(byte[] d, int p) { return (short)(d[p] << 8 | d[p + 1]); }

    public FilmArchive(string path, string exe) {
        ReadDpcm(exe);
        _data = File.ReadAllBytes(path);
        if (_data.Length < HeaderSize || Encoding.ASCII.GetString(_data, 0, 16) != "MMFW Films\0\0\0\0\0\0")
            throw new FilmFault("not an MMFW Films archive");
        if (U16(0x10) != 0x4D4D || U16(0x12) != 3)
            throw new FilmFault("the marker at 0x10 is not MM 00 03");
        int n = U16(0x22);
        long indexEnd = 0x2A + 40L * n;
        long shared = indexEnd + 2 + 26L * n;
        if (shared + 2 > _data.Length)
            throw new FilmFault("the index and type block run past the file's end");

        _offsets = new int[n + 1];
        for (int i = 0; i <= n; i++) {
            uint o = U32(HeaderSize + 4 * i);
            if (o > _data.Length || (i > 0 && o < _offsets[i - 1]))
                throw new FilmFault("offset " + i + " is out of order or past the file's end");
            _offsets[i] = (int)o;
        }
        if (_offsets[n] != _data.Length)
            throw new FilmFault("the last offset is not the file size");

        // The type block: version, then for each film its flags, palette,
        // rectangle, scratch size, four tracks, lateness, read buffer and
        // data rate, each an array; then the shared palettes.
        int block = (int)indexEnd;
        if (U16(block) != 9)
            throw new FilmFault("the type block's version is " + U16(block) + ", not 9");
        if (shared + 2 + (long)PaletteSize * U16((int)shared) != _offsets[0])
            throw new FilmFault("the type block with " + U16((int)shared) + " shared palettes doesn't end at the first member");

        int flags = block + 2, palettes = flags + n, rects = palettes + n, scratch = rects + 8 * n;
        int tracks = scratch + 4 * n, late = tracks + 4 * n, buffers = late + 2 * n, rates = buffers + 4 * n;
        Films = new Film[n];
        for (int i = 0; i < n; i++) {
            int at = 0x2A + 4 * n + NameSize * i;
            int len = Array.IndexOf(_data, (byte)0, at, NameSize) - at;
            Film f = Films[i] = new Film {
                Index = i,
                Name = Encoding.ASCII.GetString(_data, at, len < 0 ? NameSize : len),
                Flags = _data[flags + i],
                Palette = _data[palettes + i],
                Scratch = U32(scratch + 4 * i),
                Late = U16(late + 2 * i),
                Rate = U16(rates + 2 * i)
            };
            // The game counts tracks up to the first that isn't there (0x408B10).
            int count = 0;
            while (count < 4 && (_data[tracks + 4 * i + count] & 0x40) != 0)
                count++;
            f.Tracks = new byte[count];
            Array.Copy(_data, tracks + 4 * i, f.Tracks, 0, count);
            int r = rects + 8 * i;
            if ((f.Flags & 1) != 0 || f.Palette != 0)
                f.Fault = "8-bit films aren't known";
            else if (U32(r) != 0 || U16(r + 4) != Height || U16(r + 6) != Width)
                f.Fault = "the frame isn't 640x480";
        }
    }

    void ReadDpcm(string path) {
        byte[] exe = File.ReadAllBytes(path);
        int pe = BitConverter.ToInt32(exe, 0x3C);
        uint rva = DpcmAddress - BitConverter.ToUInt32(exe, pe + 0x34);
        int section = pe + 24 + BitConverter.ToUInt16(exe, pe + 20);
        for (int i = 0; i < BitConverter.ToUInt16(exe, pe + 6); i++, section += 40) {
            uint start = BitConverter.ToUInt32(exe, section + 12), size = BitConverter.ToUInt32(exe, section + 16);
            if (rva < start || rva - start + 512 > size)
                continue;
            int at = (int)(rva - start + BitConverter.ToUInt32(exe, section + 20));
            for (int k = 0; k < 256; k++)
                _dpcm[k] = BitConverter.ToInt16(exe, at + 2 * k);
            return;
        }
        throw new FilmFault("the DPCM table isn't in the executable");
    }

    // Run a film, keeping the fault in its record. Returns frame "want" as
    // RGBA (the last for -1), or null if there is none.
    public byte[] Decode(Film f, int want) {
        if (f.Fault != "")
            return null;
        try {
            return Run(f, want);
        } catch (FilmFault e) {
            f.Fault = e.Message;
            return null;
        }
    }

    public void DecodeAll() {
        foreach (Film f in Films) {
            Decode(f, -1);
            f.Samples = null;
        }
    }

    static string Hex(byte[] hash) { return Convert.ToHexString(hash).ToLowerInvariant(); }

    byte[] Run(Film f, int want) {
        int start = _offsets[f.Index], end = _offsets[f.Index + 1], at = start;
        byte[] screen = null, wanted = null;
        uint last = 0, need = 0;
        bool done = false;
        List<short>[] samples = new List<short>[f.Tracks.Length];
        int[,] predictor = new int[f.Tracks.Length, 2];
        Cue[] playing = new Cue[f.Tracks.Length];
        for (int i = 0; i < samples.Length; i++)
            samples[i] = new List<short>();

        using (IncrementalHash pictures = IncrementalHash.CreateHash(HashAlgorithmName.MD5)) {
            while (at < end) {
                string where = " at 0x" + (at - start).ToString("x");
                if (done)
                    throw new FilmFault((end - at) + " bytes follow the film's end");
                if (end - at < 8)
                    throw new FilmFault("the chunk" + where + " is cut short");
                if (U16(at) != 0xF789)
                    throw new FilmFault("the chunk" + where + " starts with " + U16(at).ToString("x4") + ", not f789");
                int type = U16(at + 2), p = at + 8;
                if (U32(at + 4) > end - p)
                    throw new FilmFault("the chunk" + where + " runs past the film's end");
                int size = (int)U32(at + 4);
                int least = type == 2 ? 12 : type == 10 ? 8 : type == 11 ? 88 : type == 7 ? 0 : 4;
                if (size < least)
                    throw new FilmFault("the chunk" + where + ", type " + type + ", is " + size + " bytes");
                try {
                    switch (type) {
                    case 2:
                        Piece(f, p, size, last, samples, predictor, playing);
                        break;
                    case 3:
                        Cue ended = playing[TrackAt(f, p)];
                        if (ended == null)
                            throw new FilmFault("track " + U32(p) + " ends but isn't playing");
                        playing[ended.Track] = null;
                        break;
                    case 6:
                    case 8:
                        uint ms = U32(p);
                        if (ms < last)
                            throw new FilmFault("the time goes back from " + last + " to " + ms + " ms");
                        if (screen == null)
                            throw new FilmFault("a time before the first frame");
                        last = ms;
                        if (type == 8) {
                            f.Waits++;
                            break;
                        }
                        if (f.Frames++ == want)
                            wanted = Rgba(screen);
                        break;
                    case 7:
                        done = true;
                        break;
                    case 10:
                        if (screen != null)
                            throw new FilmFault("a second first frame");
                        screen = Unpack(p, size, 8, pictures);
                        if (screen.Length != 4 * Width * Height)
                            throw new FilmFault("the first frame is " + screen.Length + " bytes");
                        need = Math.Max(need, U32(p));
                        for (int i = 0; i < screen.Length; i += 4)
                            if (screen[i] != 0) f.SeeThrough++;
                        break;
                    case 11:
                        if (screen == null)
                            throw new FilmFault("a change before the first frame");
                        Change(f, p, Unpack(p, size, 88, pictures), screen);
                        need = Math.Max(need, checked(U32(p) + U32(p + 4)));
                        f.Changes++;
                        break;
                    default:
                        throw new FilmFault("the type isn't known");
                    }
                } catch (FilmFault e) {
                    throw new FilmFault("the chunk" + where + ", type " + type + ", frame " + f.Frames + ": " + e.Message);
                }
                at = p + size;
            }
            if (!done)
                throw new FilmFault("the film has no end");
            foreach (Cue c in playing)
                if (c != null)
                    throw new FilmFault("track " + c.Track + " is never ended");
            if (need != f.Scratch)
                throw new FilmFault("the largest piece needs " + need + " bytes, not the type block's " + f.Scratch);
            if (f.Frames == 0)
                throw new FilmFault("the film has no frames");
            f.Length = last;
            f.Pictures = Hex(pictures.GetHashAndReset());
        }

        byte[] rgba = Rgba(screen);
        f.Last = Hex(MD5.HashData(rgba));
        f.Samples = new short[samples.Length][];
        f.Audio = new string[samples.Length];
        for (int i = 0; i < samples.Length; i++) {
            f.Samples[i] = samples[i].ToArray();
            f.Audio[i] = Hex(MD5.HashData(Bytes(f.Samples[i])));
        }
        // A piece for a track that still plays would be added to that sound.
        Cue[] before = new Cue[samples.Length];
        foreach (Cue c in f.Cues) {
            byte track = f.Tracks[c.Track];
            Cue b = before[c.Track];
            if (b != null && b.At + 1000L * b.Count / (Film.Hz(track) * Film.Channels(track)) > c.At)
                throw new FilmFault("track " + c.Track + "'s sound at frame " + c.Frame + " starts before the one at " + b.Frame + " is over");
            before[c.Track] = c;
        }
        return want < 0 ? rgba : wanted;
    }

    int TrackAt(Film f, int p) {
        if (U32(p) >= f.Tracks.Length)
            throw new FilmFault("track " + U32(p) + " of " + f.Tracks.Length);
        return (int)U32(p);
    }

    void Piece(Film f, int p, int size, uint now, List<short>[] samples, int[,] predictor, Cue[] playing) {
        uint count = U32(p);
        if (count > size - 12 || size - 12 - count > 3)
            throw new FilmFault(count + " bytes of sound in " + (size - 12));
        int t = TrackAt(f, p + 4), frame = (int)U32(p + 8);
        byte track = f.Tracks[t];
        if (playing[t] == null) {
            if (frame != f.Frames)
                throw new FilmFault("track " + t + " starts on frame " + frame);
            playing[t] = new Cue { Track = t, Frame = frame, First = samples[t].Count, At = now };
            f.Cues.Add(playing[t]);
        }
        int channels = Film.Channels(track), from = p + 12;
        bool dpcm = (track & 0x10) != 0;
        if (!dpcm && (track & 4) == 0)
            throw new FilmFault("8-bit sound isn't known");
        if (count % (dpcm ? channels : 2 * channels) != 0)
            throw new FilmFault(count + " bytes isn't whole samples");
        if (dpcm) { // the last samples carry over from the track's sound before
            for (int i = 0; i < count; i++) {
                byte b = _data[from + i];
                int v = _dpcm[b], c = i % channels;
                if ((b & 0x7F) >= 0x30 && b != 0xF8)
                    v += predictor[t, c];
                predictor[t, c] = (short)v;
                samples[t].Add((short)v);
            }
        } else {
            for (int i = 0; i < count; i += 2)
                samples[t].Add((short)U16(from + i));
        }
        playing[t].Count = samples[t].Count - playing[t].First;
        f.Pieces++;
    }

    byte[] Unpack(int p, int size, int header, IncrementalHash pictures) {
        uint packed = U32(p), unpacked = U32(p + 4);
        if (packed > size - header || size - header - packed > 3)
            throw new FilmFault(packed + " packed bytes in " + (size - header));
        if (unpacked > 0x1000000)
            throw new FilmFault(unpacked + " bytes are too many to unpack");
        byte[] d = Lzo1x(_data, p + header, (int)packed, (int)unpacked);
        pictures.AppendData(d);
        return d;
    }

    // Runs over the whole frame's bytes: how many to skip, then n. A positive
    // n copies n bytes; a negative one fills -n with the next pixel.
    void Change(Film f, int p, byte[] d, byte[] screen) {
        bool[] inside = new bool[Width * Height];
        for (int i = 0; i < 10; i++) {
            int r = p + 8 + 8 * i;
            int top = S16(_data, r), left = S16(_data, r + 2), bottom = S16(_data, r + 4), right = S16(_data, r + 6);
            if (top >= bottom || left >= right)
                continue;
            if (top < 0 || left < 0 || bottom > Height || right > Width)
                throw new FilmFault("rectangle " + i + " is off the screen");
            for (int y = top; y < bottom; y++)
                Array.Fill(inside, true, y * Width + left, right - left);
        }
        int at = 0, to = 0;
        while (at < d.Length) {
            if (d.Length - at < 4)
                throw new FilmFault("the last run is cut short");
            int skip = S16(d, at), n = S16(d, at + 2), count = Math.Abs(n);
            at += 4;
            to += skip;
            if (skip < 0 || (skip & 3) != 0 || (count & 3) != 0 || count > screen.Length - to)
                throw new FilmFault("a run of " + n + " after " + skip + " ends off the frame or between pixels");
            if ((n < 0 ? 4 : n) > d.Length - at)
                throw new FilmFault("the last run is cut short");
            for (int i = 0; i < count; i += 4) {
                int from = n < 0 ? at : at + i;
                if (!inside[(to + i) / 4])
                    throw new FilmFault("pixel " + (to + i) / 4 + " is outside the rectangles");
                Array.Copy(d, from, screen, to + i, 4);
                if (d[from] != 0) f.SeeThrough++;
            }
            to += count;
            at += n < 0 ? 4 : n;
        }
    }

    // Colours are stored as alpha, red, green, blue, with alpha 0 opaque.
    static byte[] Rgba(byte[] s) {
        byte[] o = new byte[s.Length];
        for (int i = 0; i < s.Length; i += 4) {
            o[i] = s[i + 1];
            o[i + 1] = s[i + 2];
            o[i + 2] = s[i + 3];
            o[i + 3] = (byte)(255 - s[i]);
        }
        return o;
    }

    public static byte[] Bytes(short[] samples) {
        byte[] b = new byte[2 * samples.Length];
        Buffer.BlockCopy(samples, 0, b, 0, b.Length);
        return b;
    }

    // A track as it is heard: each sound at its frame's time.
    public static byte[] Timeline(Film f, int t) {
        byte track = f.Tracks[t];
        int channels = Film.Channels(track), hz = Film.Hz(track), total = 0;
        foreach (Cue c in f.Cues)
            if (c.Track == t)
                total = Math.Max(total, Place(c, hz, channels) + c.Count);
        short[] o = new short[total];
        foreach (Cue c in f.Cues)
            if (c.Track == t)
                Array.Copy(f.Samples[t], c.First, o, Place(c, hz, channels), c.Count);
        return Bytes(o);
    }

    static int Place(Cue c, int hz, int channels) {
        return (int)((long)c.At * hz / 1000) * channels;
    }

    // One LZO1X stream. "state" is how many literals followed the last match
    // (0 to 3), or 4 after a run of literals: it decides what an instruction
    // below 16 means.
    static byte[] Lzo1x(byte[] src, int ip, int size, int expected) {
        int end = ip + size, op = 0, state = 0;
        byte[] dst = new byte[expected];

        Func<int> next = () => {
            if (ip >= end)
                throw new FilmFault("the LZO1X stream is cut short");
            return src[ip++];
        };
        Func<int, int> length = (int max) => { // a length too big for the instruction
            int n = max, b;
            while ((b = next()) == 0)
                n = checked(n + 255);
            return n + b;
        };
        Action<int> literals = (int n) => {
            if (n > end - ip)
                throw new FilmFault("the LZO1X stream is cut short");
            if (n > expected - op)
                throw new FilmFault("the LZO1X stream makes more than " + expected + " bytes");
            Array.Copy(src, ip, dst, op, n);
            ip += n;
            op += n;
        };

        if (ip < end && src[ip] > 17) {
            int n = src[ip++] - 17;
            literals(n);
            state = n < 4 ? n : 4;
        }
        for (;;) {
            int t = next(), len, dist, tail;
            if (t < 16 && state == 0) {
                literals(3 + (t != 0 ? t : length(15)));
                state = 4;
                continue;
            }
            if (t < 16) {
                dist = (next() << 2) + (t >> 2) + (state == 4 ? 2049 : 1);
                len = state == 4 ? 3 : 2;
                tail = t & 3;
            } else if (t < 64) {
                int max = t < 32 ? 7 : 31;
                len = 2 + ((t & max) != 0 ? t & max : length(max));
                int v = next();
                v |= next() << 8;
                dist = (v >> 2) + 1;
                tail = v & 3;
                if (t < 32) {
                    dist += ((t & 8) << 11) + 16383;
                    if (dist == 16384) {
                        if (len != 3 || tail != 0)
                            throw new FilmFault("the LZO1X end marker is malformed");
                        break;
                    }
                }
            } else {
                dist = (next() << 3) + ((t >> 2) & 7) + 1;
                len = (t >> 5) + 1;
                tail = t & 3;
            }
            if (dist > op)
                throw new FilmFault("an LZO1X match starts before the output");
            if (len > expected - op)
                throw new FilmFault("the LZO1X stream makes more than " + expected + " bytes");
            for (; len > 0; len--, op++) // the match may overlap what it writes
                dst[op] = dst[op - dist];
            literals(tail);
            state = tail;
        }
        if (op != expected)
            throw new FilmFault("the LZO1X stream makes " + op + " bytes, not " + expected);
        if (ip != end)
            throw new FilmFault((end - ip) + " bytes follow the LZO1X stream");
        return dst;
    }
}

} // namespace
'@

function Get-FilmFiles([string[]]$Paths) {
    foreach ($p in $Paths) {
        $item = Get-Item -LiteralPath $p
        if ($item.PSIsContainer) {
            Get-ChildItem -LiteralPath $item.FullName -File | Where-Object Extension -EQ '.mmf' | Sort-Object Name
        } else {
            $item
        }
    }
}

function Format-Film($f) {
    $ok = -not $f.Fault
    [pscustomobject]@{
        Index    = $f.Index
        Name     = $f.Name
        Frames   = if ($ok) { $f.Frames } else { 0 }
        Length   = $f.Length
        Tracks   = @($f.Tracks | ForEach-Object { '{0:x2}' -f $_ }) -join ' '
        Sounds   = if ($ok) { @($f.Cues | ForEach-Object { "$($_.Track)@$($_.Frame)" }) -join ' ' } else { '' }
        Pictures = if ($ok) { $f.Pictures } else { 'FAIL' }
        Last     = if ($ok) { $f.Last } else { 'FAIL' }
        Audio    = if ($ok) { $f.Audio -join ' ' } else { 'FAIL' }
    }
}

function Save-Png([byte[]]$rgba, [int]$width, [int]$height, [string]$file) {
    Add-Type -AssemblyName System.Drawing
    $bgra = [byte[]]$rgba.Clone()
    for ($i = 0; $i -lt $bgra.Length; $i += 4) { $bgra[$i] = $rgba[$i + 2]; $bgra[$i + 2] = $rgba[$i] }
    $bmp = [System.Drawing.Bitmap]::new($width, $height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    try {
        $all = [System.Drawing.Rectangle]::new(0, 0, $width, $height)
        $bits = $bmp.LockBits($all, [System.Drawing.Imaging.ImageLockMode]::WriteOnly, $bmp.PixelFormat)
        [System.Runtime.InteropServices.Marshal]::Copy($bgra, 0, $bits.Scan0, $bgra.Length)
        $bmp.UnlockBits($bits)
        $bmp.Save($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($file), [System.Drawing.Imaging.ImageFormat]::Png)
    } finally {
        $bmp.Dispose()
    }
}

function Save-Wav([byte[]]$bytes, [int]$rate, [int]$channels, [string]$file) {
    $w = [IO.BinaryWriter]::new([IO.File]::Create($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($file)))
    try {
        $w.Write([Text.Encoding]::ASCII.GetBytes('RIFF'))
        $w.Write([int](36 + $bytes.Length))
        $w.Write([Text.Encoding]::ASCII.GetBytes('WAVEfmt '))
        $w.Write([int]16)
        $w.Write([int16]1)
        $w.Write([int16]$channels)
        $w.Write([int]$rate)
        $w.Write([int](2 * $channels * $rate))
        $w.Write([int16](2 * $channels))
        $w.Write([int16]16)
        $w.Write([Text.Encoding]::ASCII.GetBytes('data'))
        $w.Write([int]$bytes.Length)
        $w.Write($bytes)
    } finally {
        $w.Dispose()
    }
}

$files = @(Get-FilmFiles $Path)
if ($files.Count -eq 0) {
    Write-Error 'No MMFW Films archive (*.MMF) found.' -ErrorAction Continue
    exit 2
}
$exeSha256 = '136a276872803ac99b0d050b21cc3a83f8e1608f2394c33865cfff781fb20271'
if (-not (Test-Path -LiteralPath $Exe) -or (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash -ne $exeSha256) {
    Write-Error "$Exe is not Jinx's known Scooby.exe. Give it with -Exe." -ErrorAction Continue
    exit 2
}
$Exe = Convert-Path -LiteralPath $Exe

if ($Name) {
    foreach ($file in $files) {
        $a = [TerraGlyph161.FilmArchive]::new($file.FullName, $Exe)
        $f = $a.Films | Where-Object Name -EQ $Name | Select-Object -First 1
        if (-not $f) { continue }
        $rgba = $a.Decode($f, $Frame)
        Write-Host "$($file.Name):"
        Format-Film $f | Format-List | Out-String -Width 400 | Write-Host
        if ($f.Fault) {
            Write-Host "FAIL $($file.Name) $($f.Name): $($f.Fault)"
            exit 1
        }
        if ($Png) {
            if (-not $rgba) {
                Write-Error "$($f.Name) has $($f.Frames) frames, not a frame $Frame." -ErrorAction Continue
                exit 2
            }
            Save-Png $rgba ([TerraGlyph161.FilmArchive]::Width) ([TerraGlyph161.FilmArchive]::Height) $Png
            Write-Host "Wrote $Png"
        }
        if ($Wav) {
            if ($Track -lt 0 -or $Track -ge $f.Tracks.Count) {
                Write-Error "$($f.Name) has $($f.Tracks.Count) tracks, not a track $Track." -ErrorAction Continue
                exit 2
            }
            $t = $f.Tracks[$Track]
            Save-Wav ([TerraGlyph161.FilmArchive]::Timeline($f, $Track)) ([TerraGlyph161.Film]::Hz($t)) ([TerraGlyph161.Film]::Channels($t)) $Wav
            Write-Host "Wrote $Wav"
        }
        exit 0
    }
    Write-Error "No film named $Name." -ErrorAction Continue
    exit 2
}

if ($OutDir -and -not $NoCsv) { New-Item -ItemType Directory -Force -Path $OutDir | Out-Null }
$bad = 0
$total = 0
$rows = foreach ($file in $files) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    try {
        $a = [TerraGlyph161.FilmArchive]::new($file.FullName, $Exe)
    } catch {
        $e = $_.Exception
        while ($e.InnerException) { $e = $e.InnerException }
        Write-Host "FAIL $($file.Name): $($e.Message)"
        $bad++
        continue
    }
    $a.DecodeAll()
    $sw.Stop()
    $failed = @($a.Films | Where-Object Fault)
    foreach ($f in $failed) { Write-Host "FAIL $($file.Name) $($f.Index) $($f.Name): $($f.Fault)" }
    $bad += $failed.Count
    $total += $a.Films.Count
    if (-not $NoCsv) {
        $dir = if ($OutDir) { $OutDir } else { $file.DirectoryName }
        $a.Films | ForEach-Object { Format-Film $_ } |
            Export-Csv -LiteralPath (Join-Path $dir ($file.Name + '.films.csv')) -NoTypeInformation -Encoding utf8
    }
    $good = @($a.Films | Where-Object { -not $_.Fault })
    [pscustomobject]@{
        Archive    = $file.Name
        Films      = $a.Films.Count
        Frames     = [long]($good | ForEach-Object { $_.Frames } | Measure-Object -Sum).Sum
        Changes    = [long]($good | Measure-Object Changes -Sum).Sum
        Pieces     = [long]($good | Measure-Object Pieces -Sum).Sum
        Sounds     = [long]($good | ForEach-Object { $_.Cues.Count } | Measure-Object -Sum).Sum
        Waits      = [long]($good | Measure-Object Waits -Sum).Sum
        Ms         = [long]($good | Measure-Object Length -Sum).Sum
        SeeThrough = [long]($good | Measure-Object SeeThrough -Sum).Sum
        Late       = @($a.Films.Late | Sort-Object -Unique) -join '/'
        Rate       = @($a.Films.Rate | Sort-Object -Unique) -join '/'
        Failed     = $failed.Count
        Seconds    = [Math]::Round($sw.Elapsed.TotalSeconds, 1)
    }
}
$rows | Format-Table -Property * -AutoSize | Out-String -Width 220 | Write-Host
Write-Host "$($files.Count) archive(s), $total film(s), $bad fault(s)"
if ($bad -gt 0) { exit 1 }
exit 0
