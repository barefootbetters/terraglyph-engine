<#
.SYNOPSIS
    Decode the pictures of TerraGlyph Gen 2/3 MMFW Pictures archives (.MMP)
    and hash each one (WP-149).

.DESCRIPTION
    Reads an archive's index and the pictures' type block, then decodes every
    picture and checks it:

      - the block's version (0x0C), and its length against the first member;
      - the LZO1X stream, if the picture has one: it ends on its end marker,
        at the member's last byte, after exactly the size the block gives;
      - the pixels: a flat picture's rows fill the rest of the member exactly.
        A row table passes the checks Jinx's Scooby.exe makes at 0x4107C0
        (the row offsets ascend, the pixel offsets never descend, each row's
        runs stop exactly at the width, and the drawn widths match the row's
        pixel bytes), and its pixels end at the member's end.

    For each archive it writes <archive>.pictures.csv beside it (or in
    -OutDir): Index, Name, Width, Height, Flags, Palette, Md5. The MD5 covers
    width x height x 4 bytes in the order red, green, blue, alpha, with normal
    alpha (255 is opaque; the archives store it inverted), and 0, 0, 0, 0 for
    a pixel a row table doesn't draw. The engine's level-3 picture check
    hashes the same bytes, so its log is compared with these CSVs.

    An 8-bit picture with no palette (one mask in Case File #1 has none) is
    written as opaque grey, its index as the level.

    Archives are game data and the CSVs quote their member names: keep both,
    and any PNG, local (tools/exes/ is gitignored).

    Layout: docs/formats/mmfw-pictures.md.

.PARAMETER Path
    .MMP archives, or folders whose *.MMP files are probed.

.PARAMETER OutDir
    Where the CSVs go. Default: beside each archive.

.PARAMETER NoCsv
    Decode and summarize only.

.PARAMETER Name
    Decode only this picture (the archive's own name for it, any case), print
    its CSV row, and write no CSV. Needs one archive that holds it.

.PARAMETER Png
    With -Name: also write the picture to this file.

.EXAMPLE
    pwsh tools\Get-MmfwPicture.ps1 tools\exes\jinx

.EXAMPLE
    pwsh tools\Get-MmfwPicture.ps1 tools\exes\jinx -Name BKGD_MainMenu.PICT -Png $env:TEMP\menu.png

.NOTES
    Exit codes: 0 every picture decoded, 1 at least one failed, 2 no archive
    or no such picture.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0, ValueFromRemainingArguments = $true)]
    [string[]]$Path,

    [string]$OutDir,

    [switch]$NoCsv,

    [string]$Name,

    [string]$Png
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($Png -and -not $Name) {
    Write-Error '-Png needs -Name.' -ErrorAction Continue
    exit 2
}

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Security.Cryptography;
using System.Text;

namespace TerraGlyph149 {

public class PictureFault : Exception {
    public PictureFault(string message) : base(message) { }
}

public class Picture {
    public int Index;
    public string Name;
    public int Width, Height;
    public byte Flags, Palette;
    public uint Unpacked;      // size once decompressed, 0 if not compressed
    public int PaddedRunBytes; // leftover bytes after the last row's runs
    public string Md5 = "";
    public string Fault = "";
}

public class PictureArchive {
    const int HeaderSize = 0x24, NameSize = 32, PaletteSize = 1024;

    readonly byte[] _data;
    readonly int[] _offsets;
    readonly int _sharedStart, _sharedCount;
    public readonly Picture[] Pictures;

    int U16(int p) { return _data[p] << 8 | _data[p + 1]; }
    uint U32(int p) { return (uint)U16(p) << 16 | (uint)U16(p + 2); }

    public PictureArchive(string path) {
        _data = File.ReadAllBytes(path);
        if (_data.Length < HeaderSize || Encoding.ASCII.GetString(_data, 0, 16) != "MMFW Pictures\0\0\0")
            throw new PictureFault("not an MMFW Pictures archive");
        if (U16(0x10) != 0x4D4D || U16(0x12) != 3)
            throw new PictureFault("the marker at 0x10 is not MM 00 03");
        int n = U16(0x22);
        long indexEnd = 0x2A + 40L * n;
        long shared = indexEnd + 2 + 11L * n;
        if (shared + 2 > _data.Length)
            throw new PictureFault("the index and type block run past the file's end");

        _offsets = new int[n + 1];
        for (int i = 0; i <= n; i++) {
            uint o = U32(HeaderSize + 4 * i);
            if (o > _data.Length || (i > 0 && o < _offsets[i - 1]))
                throw new PictureFault("offset " + i + " is out of order or past the file's end");
            _offsets[i] = (int)o;
        }
        if (_offsets[n] != _data.Length)
            throw new PictureFault("the last offset is not the file size");

        // The type block: version, N skipped flags, N flags, N sizes, N
        // decompressed sizes, N palette numbers, then the shared palettes.
        int block = (int)indexEnd;
        if (U16(block) != 0x0C)
            throw new PictureFault("the type block's version is 0x" + U16(block).ToString("x4") + ", not 0x000c");
        _sharedCount = U16((int)shared);
        _sharedStart = (int)shared + 2;
        if ((long)_sharedStart + (long)PaletteSize * _sharedCount != _offsets[0])
            throw new PictureFault("the type block with " + _sharedCount + " shared palettes doesn't end at the first member");

        int flags = block + 2 + n, sizes = flags + n, unpacked = sizes + 4 * n, palettes = unpacked + 4 * n;
        Pictures = new Picture[n];
        for (int i = 0; i < n; i++) {
            int at = 0x2A + 4 * n + NameSize * i;
            int len = Array.IndexOf(_data, (byte)0, at, NameSize) - at;
            Pictures[i] = new Picture {
                Index = i,
                Name = Encoding.ASCII.GetString(_data, at, len < 0 ? NameSize : len),
                Flags = _data[flags + i],
                Height = U16(sizes + 4 * i),
                Width = U16(sizes + 4 * i + 2),
                Unpacked = U32(unpacked + 4 * i),
                Palette = _data[palettes + i]
            };
        }
    }

    // Decode, keeping the fault in the record. Null if the picture failed.
    public byte[] Decode(Picture p) {
        try {
            byte[] rgba = DecodePixels(p);
            p.Md5 = Convert.ToHexString(MD5.HashData(rgba)).ToLowerInvariant();
            return rgba;
        } catch (PictureFault f) {
            p.Fault = f.Message;
            return null;
        }
    }

    public void DecodeAll() {
        foreach (Picture p in Pictures)
            Decode(p);
    }

    byte[] DecodePixels(Picture p) {
        int start = _offsets[p.Index], size = _offsets[p.Index + 1] - start;
        byte[] d;
        if (p.Unpacked != 0) {
            d = Lzo1x(_data, start, size, checked((int)p.Unpacked));
        } else {
            d = new byte[size];
            Array.Copy(_data, start, d, 0, size);
        }
        if (p.Width == 0 || p.Height == 0)
            throw new PictureFault("the size is " + p.Width + "x" + p.Height);

        int bpp = (p.Flags & 0x01) != 0 ? 1 : 4;
        int pos = 0;
        byte[] pal = null;
        int palAt = 0;
        if (p.Palette == 1) {
            if (d.Length < PaletteSize)
                throw new PictureFault(d.Length + " bytes are too few for the palette");
            pal = d;
            pos = PaletteSize;
        } else if (p.Palette >= 2) {
            if (p.Palette - 2 >= _sharedCount)
                throw new PictureFault("shared palette " + (p.Palette - 2) + " of " + _sharedCount);
            pal = _data;
            palAt = _sharedStart + PaletteSize * (p.Palette - 2);
        }

        byte[] rgba = new byte[4 * p.Width * p.Height];
        if ((p.Flags & 0x10) != 0)
            DecodeRowTable(p, d, pos, bpp, pal, palAt, rgba);
        else
            DecodeFlat(p, d, pos, bpp, pal, palAt, rgba);
        return rgba;
    }

    static void DecodeFlat(Picture p, byte[] d, int pos, int bpp, byte[] pal, int palAt, byte[] rgba) {
        int stride = (p.Width * bpp + 3) & ~3;
        if ((long)stride * p.Height != d.Length - pos)
            throw new PictureFault((d.Length - pos) + " bytes of pixels, not " + (long)stride * p.Height);
        for (int y = 0; y < p.Height; y++)
            Convert32(d, pos + y * stride, bpp, pal, palAt, rgba, 4 * p.Width * y, p.Width);
    }

    static void DecodeRowTable(Picture p, byte[] d, int t, int bpp, byte[] pal, int palAt, byte[] rgba) {
        int h = p.Height, w = p.Width, size = d.Length - t;
        int table = 2 * (2 * h + 1);
        if (size < table)
            throw new PictureFault("the row table is " + table + " bytes, but " + size + " are left");
        int[] off = new int[2 * h + 1];
        for (int i = 0; i <= 2 * h; i++) {
            off[i] = d[t + 2 * i] << 8 | d[t + 2 * i + 1];
            if (off[i] > size)
                throw new PictureFault("row table offset " + i + " (0x" + off[i].ToString("x") + ") is past the end 0x" + size.ToString("x"));
            bool bad = i == 0 ? off[0] != table : i <= h ? off[i] <= off[i - 1] : off[i] < off[i - 1];
            if (bad)
                throw new PictureFault("row table offset " + i + " (0x" + off[i].ToString("x") + ") is out of order");
        }
        if (off[2 * h] != size)
            throw new PictureFault("the row table ends at 0x" + off[2 * h].ToString("x") + ", not 0x" + size.ToString("x"));

        for (int y = 0; y < h; y++) {
            int run = off[y], runEnd = off[y + 1]; // row h - 1 ends where the pixels start
            int px = off[h + y], pxEnd = off[h + y + 1];
            int x = 0;
            bool drawn = false;
            while (x < w) {
                if (run >= runEnd)
                    throw new PictureFault("row " + y + "'s runs end at " + x + " of " + w);
                int n = d[t + run++];
                if (x + n > w)
                    throw new PictureFault("row " + y + "'s runs reach " + (x + n) + ", past the width " + w);
                if (drawn) {
                    if (px + n * bpp > pxEnd)
                        throw new PictureFault("row " + y + " draws more pixels than it has");
                    Convert32(d, t + px, bpp, pal, palAt, rgba, 4 * (w * y + x), n);
                    px += n * bpp;
                }
                x += n;
                drawn = !drawn;
            }
            if (px != pxEnd)
                throw new PictureFault("row " + y + " has " + (pxEnd - px) + " bytes of pixels left over");
            // Only the last row's list may be padded, to 4 bytes.
            if (run != runEnd) {
                if (y < h - 1 || runEnd - run > 3)
                    throw new PictureFault("row " + y + " has " + (runEnd - run) + " run bytes left over");
                p.PaddedRunBytes = runEnd - run;
            }
        }
    }

    // Colours are stored as alpha, red, green, blue, with alpha 0 opaque.
    static void Convert32(byte[] s, int at, int bpp, byte[] pal, int palAt, byte[] o, int to, int count) {
        for (int i = 0; i < count; i++, to += 4) {
            if (bpp == 1 && pal == null) {
                o[to] = o[to + 1] = o[to + 2] = s[at + i];
                o[to + 3] = 255;
                continue;
            }
            byte[] c = bpp == 1 ? pal : s;
            int ci = bpp == 1 ? palAt + 4 * s[at + i] : at + 4 * i;
            o[to] = c[ci + 1];
            o[to + 1] = c[ci + 2];
            o[to + 2] = c[ci + 3];
            o[to + 3] = (byte)(255 - c[ci]);
        }
    }

    // One LZO1X stream. "state" is how many literals followed the last match
    // (0 to 3), or 4 after a run of literals: it decides what an instruction
    // below 16 means.
    static byte[] Lzo1x(byte[] src, int ip, int size, int expected) {
        int end = ip + size, op = 0, state = 0;
        byte[] dst = new byte[expected];

        Func<int> next = () => {
            if (ip >= end)
                throw new PictureFault("the LZO1X stream is cut short");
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
                throw new PictureFault("the LZO1X stream is cut short");
            if (n > expected - op)
                throw new PictureFault("the LZO1X stream makes more than " + expected + " bytes");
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
                            throw new PictureFault("the LZO1X end marker is malformed");
                        break;
                    }
                }
            } else {
                dist = (next() << 3) + ((t >> 2) & 7) + 1;
                len = (t >> 5) + 1;
                tail = t & 3;
            }
            if (dist > op)
                throw new PictureFault("an LZO1X match starts before the output");
            if (len > expected - op)
                throw new PictureFault("the LZO1X stream makes more than " + expected + " bytes");
            for (; len > 0; len--, op++) // the match may overlap what it writes
                dst[op] = dst[op - dist];
            literals(tail);
            state = tail;
        }
        if (op != expected)
            throw new PictureFault("the LZO1X stream makes " + op + " bytes, not " + expected);
        if (ip != end)
            throw new PictureFault((end - ip) + " bytes follow the LZO1X stream");
        return dst;
    }
}

} // namespace
'@

function Get-PictureFiles([string[]]$Paths) {
    foreach ($p in $Paths) {
        $item = Get-Item -LiteralPath $p
        if ($item.PSIsContainer) {
            Get-ChildItem -LiteralPath $item.FullName -File | Where-Object Extension -EQ '.mmp' | Sort-Object Name
        } else {
            $item
        }
    }
}

function Format-Picture($p) {
    [pscustomobject]@{
        Index   = $p.Index
        Name    = $p.Name
        Width   = $p.Width
        Height  = $p.Height
        Flags   = '0x{0:x2}' -f $p.Flags
        Palette = $p.Palette
        Md5     = if ($p.Fault) { 'FAIL' } else { $p.Md5 }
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

$files = @(Get-PictureFiles $Path)
if ($files.Count -eq 0) {
    Write-Error 'No MMFW Pictures archive (*.MMP) found.' -ErrorAction Continue
    exit 2
}

if ($Name) {
    foreach ($f in $files) {
        $a = [TerraGlyph149.PictureArchive]::new($f.FullName)
        $p = $a.Pictures | Where-Object Name -EQ $Name | Select-Object -First 1
        if (-not $p) { continue }
        $rgba = $a.Decode($p)
        Write-Host "$($f.Name):"
        Format-Picture $p | Format-Table -AutoSize | Out-String -Width 200 | Write-Host
        if ($p.Fault) {
            Write-Host "FAIL $($f.Name) $($p.Name): $($p.Fault)"
            exit 1
        }
        if ($Png) {
            Save-Png $rgba $p.Width $p.Height $Png
            Write-Host "Wrote $Png"
        }
        exit 0
    }
    Write-Error "No picture named $Name." -ErrorAction Continue
    exit 2
}

if ($OutDir -and -not $NoCsv) { New-Item -ItemType Directory -Force -Path $OutDir | Out-Null }
$bad = 0
$rows = foreach ($f in $files) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    try {
        $a = [TerraGlyph149.PictureArchive]::new($f.FullName)
    } catch {
        $e = $_.Exception
        while ($e.InnerException) { $e = $e.InnerException }
        Write-Host "FAIL $($f.Name): $($e.Message)"
        $bad++
        continue
    }
    $a.DecodeAll()
    $sw.Stop()
    $failed = @($a.Pictures | Where-Object Fault)
    foreach ($p in $failed) { Write-Host "FAIL $($f.Name) $($p.Index) $($p.Name): $($p.Fault)" }
    $bad += $failed.Count
    if (-not $NoCsv) {
        $dir = if ($OutDir) { $OutDir } else { $f.DirectoryName }
        $a.Pictures | ForEach-Object { Format-Picture $_ } |
            Export-Csv -LiteralPath (Join-Path $dir ($f.Name + '.pictures.csv')) -NoTypeInformation -Encoding utf8
    }
    [pscustomobject]@{
        Archive  = $f.Name
        Pictures = $a.Pictures.Count
        LZO1X    = @($a.Pictures | Where-Object Unpacked -NE 0).Count
        '8-bit'  = @($a.Pictures | Where-Object { $_.Flags -band 0x01 }).Count
        RowTable = @($a.Pictures | Where-Object { $_.Flags -band 0x10 }).Count
        Padded   = @($a.Pictures | Where-Object PaddedRunBytes -NE 0).Count
        Failed   = $failed.Count
        Seconds  = [Math]::Round($sw.Elapsed.TotalSeconds, 1)
    }
}
$rows | Format-Table -AutoSize | Out-String -Width 200 | Write-Host
Write-Host "$($files.Count) archive(s), $bad fault(s)"
if ($bad -gt 0) { exit 1 }
exit 0
