<#
.SYNOPSIS
    Decode the sounds of TerraGlyph Gen 2/3 MMFW Sounds archives (.MMA) and
    hash each one (WP-150).

.DESCRIPTION
    Reads an archive's index and the sounds' type block, then decodes every
    sound, whichever of the three ways it is stored, and checks it:

      - the block's version (8), and its length against the first member;
      - raw and DPCM sounds: the member's bytes give exactly the size the
        block says;
      - compressed sounds: the frame sizes add up to the rest of the member,
        each frame decodes without reading past its end, and fewer than 8
        bits are left over.

    For each archive it writes <archive>.sounds.csv beside it (or in
    -OutDir): Index, Name, Rate, Channels, Codec, Samples, LipSync, Md5.
    Samples is per channel. LipSync is the count of lip-sync bytes before the
    sound. The MD5 covers the decoded samples as signed 16-bit little-endian,
    channels alternating, without the lip-sync bytes. The engine's level-3
    sound check hashes the same bytes, so its log is compared with these CSVs.

    The codec's tables are read from Jinx's Scooby.exe, not from the fork's
    table file, so the two check each other. The executable is checked by its
    SHA-256, because the addresses hold for that release only.

    Archives are game data and the CSVs quote their member names: keep both,
    and any WAV, local (tools/exes/ is gitignored).

    Layout: docs/formats/mmfw-sounds.md.

.PARAMETER Path
    .MMA archives, or folders whose *.MMA files are probed.

.PARAMETER Exe
    Jinx's Scooby.exe. Default: tools/exes/jinx/Scooby.exe.

.PARAMETER OutDir
    Where the CSVs go. Default: beside each archive.

.PARAMETER NoCsv
    Decode and summarize only.

.PARAMETER Name
    Decode only this sound (the archive's own name for it, any case), print
    its CSV row, and write no CSV. Needs one archive that holds it.

.PARAMETER Wav
    With -Name: also write the sound to this file.

.EXAMPLE
    pwsh tools\Get-MmfwSound.ps1 tools\exes\jinx

.EXAMPLE
    pwsh tools\Get-MmfwSound.ps1 tools\exes\jinx -Name Title_Screen_Music.AIF -Wav $env:TEMP\title.wav

.NOTES
    Exit codes: 0 every sound decoded, 1 at least one failed, 2 no archive,
    no such sound, or not the known Scooby.exe.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0, ValueFromRemainingArguments = $true)]
    [string[]]$Path,

    [string]$Exe = (Join-Path $PSScriptRoot 'exes\jinx\Scooby.exe'),

    [string]$OutDir,

    [switch]$NoCsv,

    [string]$Name,

    [string]$Wav
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($Wav -and -not $Name) {
    Write-Error '-Wav needs -Name.' -ErrorAction Continue
    exit 2
}

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Security.Cryptography;
using System.Text;

namespace TerraGlyph150 {

public class SoundFault : Exception {
    public SoundFault(string message) : base(message) { }
}

// The codecs' tables, from Jinx's Scooby.exe.
public class Tables {
    static readonly uint[] TreeAddresses = {
        0x47A5B8, 0x47A6FC, 0x47A840, 0x47B204, 0x47BBC8, 0x47E14C, 0x4806D0, 0x486D54,
        0x48D3D8, 0x48D79C, 0x48DB60, 0x48E264, 0x48F028, 0x4903AC, 0x491A70, 0x493C74
    };
    const uint LongBandsAddress = 0x4AAE28, ShortBandsAddress = 0x4AAED4;
    const uint LongWindowAddress = 0x4ADB28, ShortWindowAddress = 0x4ACF28, DpcmAddress = 0x4A5EB8;

    public const int ScaleFactorBook = 16;
    public readonly int[][] Books = new int[17][]; // book 0 is silence
    public readonly int[] LongBands, ShortBands;
    public readonly double[] LongWindow, ShortWindow;
    public readonly short[] Dpcm = new short[256];
    public readonly double[] Gains = new double[97];

    readonly byte[] _exe;

    public Tables(string path) {
        _exe = File.ReadAllBytes(path);
        for (int b = 0; b < TreeAddresses.Length; b++)
            Books[b + 1] = Tree(Offset(TreeAddresses[b]));
        LongBands = Edges(LongBandsAddress, 49);
        ShortBands = Edges(ShortBandsAddress, 14);
        LongWindow = Window(LongWindowAddress, 1024);
        ShortWindow = Window(ShortWindowAddress, 128);
        int dpcm = Offset(DpcmAddress);
        for (int i = 0; i < 256; i++)
            Dpcm[i] = BitConverter.ToInt16(_exe, dpcm + 2 * i);
        for (int i = 0; i < Gains.Length; i++) {
            double p = Math.Pow(10, i / 10.0);
            Gains[i] = i < 20 ? Math.Floor(p * 16 + 0.5) / 32 : Math.Floor(p / 2 + 0.5);
        }
    }

    int Offset(uint address) {
        int pe = BitConverter.ToInt32(_exe, 0x3C);
        int table = pe + 24 + BitConverter.ToUInt16(_exe, pe + 20);
        for (int i = 0; i < BitConverter.ToUInt16(_exe, pe + 6); i++) {
            int s = table + 40 * i;
            uint start = 0x400000 + BitConverter.ToUInt32(_exe, s + 12);
            if (address >= start && address < start + BitConverter.ToUInt32(_exe, s + 16))
                return (int)(BitConverter.ToUInt32(_exe, s + 20) + address - start);
        }
        throw new SoundFault("0x" + address.ToString("x") + " is in no section of the executable");
    }

    int[] Tree(int at) {
        List<int> nodes = new List<int>();
        for (int i = 0, size = 1; i < size; i++) {
            int node = BitConverter.ToInt32(_exe, at + 4 * i);
            nodes.Add(node);
            if ((node & 0x10000) != 0)
                size = Math.Max(size, i + (node & 0xFFFF) + 1);
        }
        return nodes.ToArray();
    }

    int[] Edges(uint address, int count) {
        int[] edges = new int[count + 1]; // band b is edges[b] to edges[b + 1]
        for (int i = 0; i < count; i++)
            edges[i + 1] = BitConverter.ToUInt16(_exe, Offset(address) + 2 * i);
        return edges;
    }

    double[] Window(uint address, int count) {
        double[] w = new double[count];
        for (int i = 0; i < count; i++)
            w[i] = BitConverter.ToSingle(_exe, Offset(address) + 4 * i);
        return w;
    }
}

// The inverse transform of one block size N: y[k] is the sum over n of
// x[n] cos(pi/N (n + 1/2)(k + 1/2)).
class Transform {
    readonly int _size;
    readonly double[] _preCos, _preSin, _postCos, _postSin, _fftCos, _fftSin;

    public Transform(int size) {
        _size = size;
        int half = size / 2;
        _preCos = new double[half];
        _preSin = new double[half];
        _postCos = new double[half];
        _postSin = new double[half];
        _fftCos = new double[half / 2];
        _fftSin = new double[half / 2];
        for (int i = 0; i < half; i++) {
            double pre = -Math.PI * (i + 0.25) / size, post = -Math.PI * i / size;
            _preCos[i] = Math.Cos(pre);
            _preSin[i] = Math.Sin(pre);
            _postCos[i] = Math.Cos(post);
            _postSin[i] = Math.Sin(post);
        }
        for (int i = 0; i < half / 2; i++) {
            _fftCos[i] = Math.Cos(-2 * Math.PI * i / half);
            _fftSin[i] = Math.Sin(-2 * Math.PI * i / half);
        }
    }

    public void Run(double[] x, int at) {
        int n = _size / 2;
        double[] re = new double[n], im = new double[n];
        for (int i = 0, j = 0; i < n; i++) {
            double a = x[at + 2 * i], b = x[at + _size - 1 - 2 * i];
            re[j] = a * _preCos[i] - b * _preSin[i];
            im[j] = a * _preSin[i] + b * _preCos[i];
            int bit = n >> 1; // the next place in bit-reversed order
            for (; (j & bit) != 0; bit >>= 1)
                j ^= bit;
            j |= bit;
        }
        for (int len = 2; len <= n; len *= 2) {
            int step = n / len;
            for (int k = 0; k < len / 2; k++) {
                double c = _fftCos[k * step], s = _fftSin[k * step];
                for (int i = k; i < n; i += len) {
                    int m = i + len / 2;
                    double a = re[m] * c - im[m] * s, b = re[m] * s + im[m] * c;
                    re[m] = re[i] - a;
                    im[m] = im[i] - b;
                    re[i] += a;
                    im[i] += b;
                }
            }
        }
        for (int i = 0; i < n; i++) {
            x[at + 2 * i] = re[i] * _postCos[i] - im[i] * _postSin[i];
            x[at + _size - 1 - 2 * i] = -(re[i] * _postSin[i] + im[i] * _postCos[i]);
        }
    }
}

// One compressed sound. Frames depend on the one before, so it starts at the
// first and goes to the last.
class Codec {
    const int FrameSize = 1024, Half = 512, ShortSize = 128, ShortHalf = 64, Flat = Half - ShortHalf;
    const int MaxEscapeBits = 16; // ours: the sounds on hand need 11 at most
    const double LongScale = 1 / (512 * 1.4142135623730951), ShortScale = 1 / (64 * 1.4142135623730951);

    static readonly Transform LongTransform = new Transform(FrameSize), ShortTransform = new Transform(ShortSize);

    readonly Tables _t;
    readonly byte[] _d;
    readonly int _channels;
    readonly double[][] _x, _last; // coefficients; each channel's second half of the last block
    long _pos, _end;               // in bits
    public int LongestEscape;
    public readonly int[] BlockTypes = new int[8];

    public Codec(Tables tables, byte[] data, int channels) {
        _t = tables;
        _d = data;
        _channels = channels;
        _x = new double[channels][];
        _last = new double[channels][];
        for (int c = 0; c < channels; c++) {
            _x[c] = new double[FrameSize];
            _last[c] = new double[Half];
        }
    }

    int Bit() {
        if (_pos >= _end)
            throw new SoundFault("is cut short");
        int b = _d[_pos >> 3] >> (int)(7 - (_pos & 7)) & 1;
        _pos++;
        return b;
    }

    int Bits(int count) {
        int v = 0;
        while (count-- > 0)
            v = v << 1 | Bit();
        return v;
    }

    int Huffman(int book) {
        int[] tree = _t.Books[book];
        int i = 0;
        while ((tree[i] & 0x10000) != 0)
            i += Bit() != 0 ? 1 : tree[i] & 0xFFFF;
        return tree[i];
    }

    static double Expand(int v) {
        double a = Math.Abs(v);
        a *= Math.Sqrt(a);
        return v < 0 ? -a : a;
    }

    // Decode the frame in d[start, end) and write its samples at o[to].
    public void Frame(int start, int end, short[] o, int to) {
        _pos = 8L * start;
        _end = 8L * end;
        if (Bit() != 0)
            throw new SoundFault("starts with a 1 bit");
        int type = Bits(3);
        BlockTypes[type]++;
        if (type > 3 && type < 7)
            throw new SoundFault("has block type " + type + ", which isn't known");
        bool isShort = type == 3;

        // Neighbouring short blocks can share their scale factors and mask.
        List<int> groupEnds = new List<int>();
        for (int w = 1; isShort && w < 8; w++)
            if (Bit() == 0)
                groupEnds.Add(w);
        groupEnds.Add(isShort ? 8 : 1);

        int[] bands = isShort ? _t.ShortBands : _t.LongBands;
        int bandCount = bands.Length - 1;
        bool[] mask = null;
        if (Bit() != 0) {
            mask = new bool[groupEnds.Count * bandCount];
            for (int i = 0; i < mask.Length; i++)
                mask[i] = Bit() != 0;
        }
        for (int c = 0; c < _channels; c++)
            Coefficients(isShort, groupEnds, bands, _x[c]);
        if (_end - _pos > 7)
            throw new SoundFault("has " + (_end - _pos) + " bits left over");

        if (mask != null && _channels == 2) {
            for (int g = 0, w = 0; g < groupEnds.Count; g++)
                for (; w < groupEnds[g]; w++)
                    for (int b = 0; b < bandCount; b++)
                        if (mask[g * bandCount + b])
                            for (int i = ShortSize * w + bands[b]; i < ShortSize * w + bands[b + 1]; i++) {
                                double first = _x[0][i], second = _x[1][i];
                                _x[0][i] = second - first;
                                _x[1][i] = first + second;
                            }
        }

        double[] y = new double[FrameSize];
        for (int c = 0; c < _channels; c++) {
            Synthesize(type, _x[c], _last[c], y);
            for (int i = 0; i < FrameSize; i++)
                o[to + i * _channels + c] = (short)Math.Clamp(Math.Round(y[i], MidpointRounding.ToEven), -32768, 32767);
        }
    }

    void Coefficients(bool isShort, List<int> groupEnds, int[] bands, double[] x) {
        Array.Clear(x, 0, x.Length);
        int bandCount = bands.Length - 1, windows = isShort ? 8 : 1, total = bandCount * windows;
        int runBits = isShort ? 3 : 5, more = (1 << runBits) - 1;
        int[] books = new int[total], gains = new int[total];

        // Sections. A run of all ones goes on in the next one, even when it
        // has reached the last band.
        for (int at = 0; at < total;) {
            int book = Bits(4), run;
            do {
                run = Bits(runBits);
                if (run > total - at)
                    throw new SoundFault("has a section that runs past the last band");
                for (int i = 0; i < run; i++)
                    books[at + i] = book;
                at += run;
            } while (run == more);
        }

        // Scale factors, one a band a group, where the group has anything
        // but silence in the band.
        int gain = -1;
        for (int g = 0, first = 0; g < groupEnds.Count; first = groupEnds[g++]) {
            for (int b = 0; b < bandCount; b++) {
                bool sounds = false;
                for (int w = first; w < groupEnds[g]; w++)
                    sounds |= books[w * bandCount + b] != 0;
                if (!sounds)
                    continue;
                gain = gain < 0 ? Bits(7) : gain + Huffman(Tables.ScaleFactorBook) - 60;
                if (gain < 0 || gain >= _t.Gains.Length)
                    throw new SoundFault("has the scale factor " + gain);
                for (int w = first; w < groupEnds[g]; w++)
                    gains[w * bandCount + b] = gain;
            }
        }

        for (int i = 0; i < total; i++) {
            int book = books[i];
            if (book == 0)
                continue;
            int at = ShortSize * (i / bandCount) + bands[i % bandCount];
            int end = ShortSize * (i / bandCount) + bands[i % bandCount + 1];
            double scale = _t.Gains[gains[i]];
            while (at < end) {
                int v = Huffman(book);
                if (book <= 8) { // four signed 4-bit values
                    for (int shift = 12; shift >= 0; shift -= 4)
                        x[at++] = Expand((v >> shift & 15 ^ 8) - 8) * scale;
                    continue;
                }
                for (int shift = 8; shift >= 0; shift -= 8) { // two signed 7-bit values
                    int q = (v >> shift & 127 ^ 64) - 64;
                    if (book == 15 && Math.Abs(q) == 16)
                        q = Math.Sign(q) * Escape();
                    x[at++] = Expand(q) * scale;
                }
            }
        }
    }

    int Escape() {
        int bits = 4;
        while (Bit() != 0)
            if (++bits > MaxEscapeBits)
                throw new SoundFault("has an escape of more than " + MaxEscapeBits + " bits");
        LongestEscape = Math.Max(LongestEscape, bits);
        return (1 << bits) + Bits(bits);
    }

    // Overlap the last block's half with this one's: 2n samples from n each.
    static void Overlap(double[] o, int to, double[] last, int l, double[] now, int x, double[] window, int n) {
        for (int i = 0; i < n; i++) {
            double a = last[l + n - 1 - i], b = now[x + i];
            o[to + i] = b * window[i] - a * window[2 * n - 1 - i];
            o[to + 2 * n - 1 - i] = -a * window[i] - b * window[2 * n - 1 - i];
        }
    }

    void Synthesize(int type, double[] x, double[] last, double[] o) {
        if (type == 3) {
            for (int w = 0; w < 8; w++)
                ShortTransform.Run(x, ShortSize * w);
            for (int i = 0; i < FrameSize; i++)
                x[i] *= ShortScale;
            double[] s = new double[FrameSize];
            Overlap(s, 0, last, Flat, x, ShortHalf, _t.ShortWindow, ShortHalf);
            for (int w = 1; w < 8; w++)
                Overlap(s, ShortSize * w, x, ShortSize * (w - 1), x, ShortSize * w + ShortHalf, _t.ShortWindow, ShortHalf);
            Array.Copy(last, 0, o, 0, Flat);
            Array.Copy(s, 0, o, Flat, FrameSize - Flat);
            Array.Copy(s, FrameSize - Flat, last, 0, Flat);
            Array.Copy(x, 7 * ShortSize, last, Flat, ShortHalf);
            return;
        }

        LongTransform.Run(x, 0);
        for (int i = 0; i < FrameSize; i++)
            x[i] *= LongScale;
        if (type == 0 || type == 1) {
            Overlap(o, 0, last, 0, x, Half, _t.LongWindow, Half);
        } else { // after short blocks
            Array.Copy(last, 0, o, 0, Flat);
            Overlap(o, Flat, last, Flat, x, FrameSize - ShortHalf, _t.ShortWindow, ShortHalf);
            for (int i = 0; i < Flat; i++)
                o[Half + ShortHalf + i] = -x[FrameSize - ShortHalf - 1 - i];
        }
        if (type == 0 || type == 2) {
            Array.Copy(x, 0, last, 0, Half);
        } else { // before short blocks
            for (int i = 0; i < Flat; i++)
                last[i] = -x[Half - 1 - i];
            Array.Copy(x, 0, last, Flat, ShortHalf);
        }
    }
}

public class Sound {
    public int Index;
    public string Name;
    public int Rate, Channels, Codec;
    public byte FlagsA, FlagsB;
    public uint LipSync, Size; // bytes; Size is the decoded sound's
    public string Md5 = "";
    public string Fault = "";
}

public class SoundArchive {
    const int HeaderSize = 0x24, NameSize = 32, FrameSize = 1024;

    readonly byte[] _data;
    readonly int[] _offsets;
    readonly Tables _tables;
    public readonly Sound[] Sounds;
    public int Frames, LongestEscape;
    public readonly int[] BlockTypes = new int[8];

    int U16(int p) { return _data[p] << 8 | _data[p + 1]; }
    uint U32(int p) { return (uint)U16(p) << 16 | (uint)U16(p + 2); }

    public SoundArchive(string path, Tables tables) {
        _tables = tables;
        _data = File.ReadAllBytes(path);
        if (_data.Length < HeaderSize || Encoding.ASCII.GetString(_data, 0, 16) != "MMFW Sounds\0\0\0\0\0")
            throw new SoundFault("not an MMFW Sounds archive");
        if (U16(0x10) != 0x4D4D || U16(0x12) != 3)
            throw new SoundFault("the marker at 0x10 is not MM 00 03");
        int n = U16(0x22);
        long block = 0x2A + 40L * n, blockEnd = block + 2 + 10L * n;
        if (blockEnd > _data.Length)
            throw new SoundFault("the index and type block run past the file's end");

        _offsets = new int[n + 1];
        for (int i = 0; i <= n; i++) {
            uint o = U32(HeaderSize + 4 * i);
            if (o > _data.Length || (i > 0 && o < _offsets[i - 1]))
                throw new SoundFault("offset " + i + " is out of order or past the file's end");
            _offsets[i] = (int)o;
        }
        if (_offsets[n] != _data.Length)
            throw new SoundFault("the last offset is not the file size");

        // The type block: version, N flags A, N flags B, N lip-sync counts, N
        // decoded sizes.
        if (U16((int)block) != 8)
            throw new SoundFault("the type block's version is 0x" + U16((int)block).ToString("x4") + ", not 0x0008");
        if (blockEnd != _offsets[0])
            throw new SoundFault("the type block doesn't end at the first member");
        int flagsA = (int)block + 2, flagsB = flagsA + n, lipSync = flagsB + n, sizes = lipSync + 4 * n;
        Sounds = new Sound[n];
        for (int i = 0; i < n; i++) {
            int at = HeaderSize + 6 + 4 * n + NameSize * i;
            int len = Array.IndexOf(_data, (byte)0, at, NameSize) - at;
            byte a = _data[flagsA + i], b = _data[flagsB + i];
            Sounds[i] = new Sound {
                Index = i,
                Name = Encoding.ASCII.GetString(_data, at, len < 0 ? NameSize : len),
                FlagsA = a,
                FlagsB = b,
                Rate = (a & 3) == 0 ? 11025 : (a & 3) == 1 ? 22050 : 44100,
                Channels = (a & 8) != 0 ? 2 : 1,
                Codec = b & 3,
                LipSync = U32(lipSync + 4 * i),
                Size = U32(sizes + 4 * i)
            };
        }
    }

    // Decode, keeping the fault in the record. Null if the sound failed.
    public short[] Decode(Sound s) {
        try {
            short[] samples = DecodeSamples(s);
            s.Md5 = Convert.ToHexString(MD5.HashData(Bytes(samples))).ToLowerInvariant();
            return samples;
        } catch (SoundFault f) {
            s.Fault = f.Message;
            return null;
        }
    }

    public void DecodeAll() {
        foreach (Sound s in Sounds)
            Decode(s);
    }

    // Signed 16-bit little-endian.
    public static byte[] Bytes(short[] samples) {
        byte[] b = new byte[2 * samples.Length];
        for (int i = 0; i < samples.Length; i++) {
            b[2 * i] = (byte)samples[i];
            b[2 * i + 1] = (byte)(samples[i] >> 8);
        }
        return b;
    }

    short[] DecodeSamples(Sound s) {
        int start = _offsets[s.Index], end = _offsets[s.Index + 1];
        if ((s.FlagsA & 4) == 0)
            throw new SoundFault("the sound is 8-bit");
        if (s.LipSync > end - start)
            throw new SoundFault("the lip sync is " + s.LipSync + " bytes, but the member has " + (end - start));
        start += (int)s.LipSync;
        int frame = 2 * s.Channels;
        if (s.Size == 0 || s.Size % frame != 0 || s.Size > int.MaxValue)
            throw new SoundFault("the decoded size is " + s.Size + " bytes");

        long expected = s.Codec == 0 ? s.Size : s.Size / 2;
        if (s.Codec < 2 && end - start != expected)
            throw new SoundFault("the sound is " + (end - start) + " bytes, not " + expected);
        short[] o;
        switch (s.Codec) {
        case 0: // big-endian samples
            o = new short[s.Size / 2];
            for (int i = 0; i < o.Length; i++)
                o[i] = (short)U16(start + 2 * i);
            return o;
        case 1: // a byte a sample: the sample itself, or a step from the last
            o = new short[s.Size / 2];
            for (int i = 0; i < o.Length; i++) {
                byte b = _data[start + i];
                int v = _tables.Dpcm[b];
                if ((b & 0x7F) >= 0x30 && b != 0xF8 && i >= s.Channels)
                    v += o[i - s.Channels];
                o[i] = (short)v;
            }
            return o;
        case 2:
            return DecodeCompressed(s, start, end);
        default:
            throw new SoundFault("codec 3 isn't known");
        }
    }

    short[] DecodeCompressed(Sound s, int start, int end) {
        if (s.Rate > 24000)
            throw new SoundFault("compressed sound at " + s.Rate + " Hz isn't known");
        uint frameBytes = (uint)(2 * FrameSize * s.Channels);
        if (s.Size % frameBytes != 0)
            throw new SoundFault("the decoded size, " + s.Size + " bytes, is not whole frames");
        uint frames = s.Size / frameBytes;
        if (2L * frames > end - start)
            throw new SoundFault("the frame table is " + 2L * frames + " bytes, but the sound has " + (end - start));
        long sum = 2L * frames;
        for (int i = 0; i < frames; i++)
            sum += U16(start + 2 * i);
        if (sum != end - start)
            throw new SoundFault("the frames add up to " + sum + " bytes, but the sound has " + (end - start));

        short[] o = new short[s.Size / 2];
        Codec codec = new Codec(_tables, _data, s.Channels);
        int at = start + 2 * (int)frames;
        for (int i = 0; i < frames; i++) {
            int next = at + U16(start + 2 * i);
            try {
                codec.Frame(at, next, o, FrameSize * s.Channels * i);
            } catch (SoundFault f) {
                throw new SoundFault("frame " + i + " of " + frames + " " + f.Message);
            }
            at = next;
        }
        Frames += (int)frames;
        LongestEscape = Math.Max(LongestEscape, codec.LongestEscape);
        for (int i = 0; i < 8; i++)
            BlockTypes[i] += codec.BlockTypes[i];
        return o;
    }
}

} // namespace
'@

function Get-SoundFiles([string[]]$Paths) {
    foreach ($p in $Paths) {
        $item = Get-Item -LiteralPath $p
        if ($item.PSIsContainer) {
            Get-ChildItem -LiteralPath $item.FullName -File | Where-Object Extension -EQ '.mma' | Sort-Object Name
        } else {
            $item
        }
    }
}

$codecNames = 'raw', 'DPCM', 'compressed', 'unknown'

function Format-Sound($s) {
    [pscustomobject]@{
        Index    = $s.Index
        Name     = $s.Name
        Rate     = $s.Rate
        Channels = $s.Channels
        Codec    = $codecNames[$s.Codec]
        Samples  = $s.Size / (2 * $s.Channels)
        LipSync  = $s.LipSync
        Md5      = if ($s.Fault) { 'FAIL' } else { $s.Md5 }
    }
}

function Save-Wav([int16[]]$samples, [int]$rate, [int]$channels, [string]$file) {
    $bytes = [TerraGlyph150.SoundArchive]::Bytes($samples)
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

$files = @(Get-SoundFiles $Path)
if ($files.Count -eq 0) {
    Write-Error 'No MMFW Sounds archive (*.MMA) found.' -ErrorAction Continue
    exit 2
}
$exeSha256 = '136a276872803ac99b0d050b21cc3a83f8e1608f2394c33865cfff781fb20271'
if (-not (Test-Path -LiteralPath $Exe) -or (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash -ne $exeSha256) {
    Write-Error "$Exe is not Jinx's known Scooby.exe. Give it with -Exe." -ErrorAction Continue
    exit 2
}
$tables = [TerraGlyph150.Tables]::new((Convert-Path -LiteralPath $Exe))

if ($Name) {
    foreach ($f in $files) {
        $a = [TerraGlyph150.SoundArchive]::new($f.FullName, $tables)
        $s = $a.Sounds | Where-Object Name -EQ $Name | Select-Object -First 1
        if (-not $s) { continue }
        $samples = $a.Decode($s)
        Write-Host "$($f.Name):"
        Format-Sound $s | Format-Table -AutoSize | Out-String -Width 200 | Write-Host
        if ($s.Fault) {
            Write-Host "FAIL $($f.Name) $($s.Name): $($s.Fault)"
            exit 1
        }
        if ($Wav) {
            Save-Wav $samples $s.Rate $s.Channels $Wav
            Write-Host "Wrote $Wav"
        }
        exit 0
    }
    Write-Error "No sound named $Name." -ErrorAction Continue
    exit 2
}

if ($OutDir -and -not $NoCsv) { New-Item -ItemType Directory -Force -Path $OutDir | Out-Null }
$bad = 0
$rows = foreach ($f in $files) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    try {
        $a = [TerraGlyph150.SoundArchive]::new($f.FullName, $tables)
    } catch {
        $e = $_.Exception
        while ($e.InnerException) { $e = $e.InnerException }
        Write-Host "FAIL $($f.Name): $($e.Message)"
        $bad++
        continue
    }
    $a.DecodeAll()
    $sw.Stop()
    $failed = @($a.Sounds | Where-Object Fault)
    foreach ($s in $failed) { Write-Host "FAIL $($f.Name) $($s.Index) $($s.Name): $($s.Fault)" }
    $bad += $failed.Count
    if (-not $NoCsv) {
        $dir = if ($OutDir) { $OutDir } else { $f.DirectoryName }
        $a.Sounds | ForEach-Object { Format-Sound $_ } |
            Export-Csv -LiteralPath (Join-Path $dir ($f.Name + '.sounds.csv')) -NoTypeInformation -Encoding utf8
    }
    [pscustomobject]@{
        Archive    = $f.Name
        Sounds     = $a.Sounds.Count
        Raw        = @($a.Sounds | Where-Object Codec -EQ 0).Count
        DPCM       = @($a.Sounds | Where-Object Codec -EQ 1).Count
        Compressed = @($a.Sounds | Where-Object Codec -EQ 2).Count
        Frames     = $a.Frames
        BlockTypes = $a.BlockTypes -join '/'
        Escape     = $a.LongestEscape
        Failed     = $failed.Count
        Seconds    = [Math]::Round($sw.Elapsed.TotalSeconds, 1)
    }
}
$rows | Format-Table -AutoSize | Out-String -Width 200 | Write-Host
Write-Host "$($files.Count) archive(s), $bad fault(s)"
if ($bad -gt 0) { exit 1 }
exit 0
