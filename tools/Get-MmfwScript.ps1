<#
.SYNOPSIS
    Read the objects of TerraGlyph Gen 2/3 MMFW Scripts archives (.mms) and
    check each one (WP-151; the cursors since WP-152).

.DESCRIPTION
    Reads an archive's little-endian ("II") index and the scripts' block: the
    schema of types and their record sizes, then each object's record count,
    type and name. It checks, in this order, so that each fault is caught by
    its own check:

      1. the block's version (12);
      2. each count and length against the block;
      3. that the type names number the types, and the object names the
         members;
      4. that the block ends at the first member;
      5. that base + count - 1, from the block's header, is the last object;
      6. each object's type against the type count, then its member's size:
         its record count times its type's size, plus, for Animation and
         SceneSplashScreen only, whole NUL-ended strings;
      7. the references in the mapped types (MummyApplication,
         MainMenuScene, ThreeStateButton, Picture, Sound; CursorSet, Cursor
         and RawPicture, PictureList in Case File #1, since WP-152; SoundScene
         and Slider since WP-154; SignInScene, Letter, TextDisplay and
         SelectableTextDisplay since WP-155). An object field must land on
         an object of the expected type, and a picture or sound field on a
         member of an archive in the same folder;
      8. each Slider's groove: level, and running left to right (WP-154);
      9. each SignInScene's letters: every one its map types has a button
         (but the space, which button 5 types), and a picture in its name's
         font and each list row's two fonts (WP-155).

    References follow Jinx's Scooby.exe (0x419DB0 and 0x412CA0): an object
    field's 0 is none, a negative v is the object base + |v| - 1 and a
    positive one v - 1, split into an archive ID (by 0x7FFF, plus the
    header's ID offset) and an index. A picture or sound field's FFFFFFFF is
    none; otherwise its high 16 bits are an archive ID and the low 16 the
    member.

    For each archive it writes <archive>.scripts.csv beside it (or in
    -OutDir): Index, Name, Type, Records, Bytes, Strings, Md5, the MD5 of the
    whole member. The engine's level-3 script check logs the same values, so
    its log is compared with these CSVs.

    It also writes <archive>.cursors.csv: one row for each record of each
    CursorSet (WP-152): Set, Id, Object, Name, HotX, HotY, Time, Field10,
    Frames and Pictures, the frames as "<archive> <member>" joined by "|".

    And <archive>.sound.csv (WP-154): Index, Name, Type and Fields, one row
    for each SoundScene and Slider that passes, its fields with each
    reference named. The engine's level-3 "slider" and "sound scene" lines
    give the same text.

    And <archive>.signin.csv (WP-155): Index, Name, Type and Fields, one row
    for each SignInScene, Letter, TextDisplay, SelectableTextDisplay and
    CharacterToLetterMap that passes. A Letter's row gives its count, its
    lowest and highest IDs and the MD5 of its "<id> <archive> <member>"
    lines; a map's, its count and the MD5 of its "<character> <id>" lines.
    The engine's level-3 "sign in" lines give the same text.

    Archives are game data and the CSVs quote their object names: keep both
    local (tools/exes/ is gitignored).

    Layout: docs/formats/mmfw-scripts.md.

.PARAMETER Path
    .mms archives, or folders whose *.mms files are probed.

.PARAMETER OutDir
    Where the CSVs go. Default: beside each archive.

.PARAMETER NoCsv
    Check and summarize only.

.PARAMETER Name
    Print one object (its name, any case): its row, and for a mapped type
    its fields with each reference named. Any other type's records are shown
    as hex. Writes no CSV. Needs one archive that holds it.

.EXAMPLE
    pwsh tools\Get-MmfwScript.ps1 tools\exes\jinx tools\exes\activity tools\exes\casefile1

.EXAMPLE
    pwsh tools\Get-MmfwScript.ps1 tools\exes\jinx -Name theMainMenuScene

.NOTES
    Exit codes: 0 every object passed, 1 at least one fault, 2 no archive or
    no such object.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0, ValueFromRemainingArguments = $true)]
    [string[]]$Path,

    [string]$OutDir,

    [switch]$NoCsv,

    [string]$Name
)

Set-StrictMode -Version Latest
$script:AnimFault = $false
$ErrorActionPreference = 'Stop'

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Security.Cryptography;
using System.Text;

namespace TerraGlyph151 {

public class ScriptFault : Exception {
    public ScriptFault(string message) : base(message) { }
}

public class ScriptObject {
    public int Index;
    public string Name;
    public string Type;
    public int TypeIndex;
    public uint Records;
    public int Start, Bytes;
    public int Strings;
    public string Md5 = "";
    public string Fault = "";
}

// Another archive in the folder, for the resource references.
public class Neighbour {
    public string File, Tag;
    public int Id, Count;

    public static Neighbour Read(string path) {
        byte[] h = new byte[0x24];
        using (FileStream f = System.IO.File.OpenRead(path)) {
            if (f.Read(h, 0, h.Length) != h.Length)
                return null;
        }
        string tag = Encoding.ASCII.GetString(h, 0, 16).TrimEnd('\0');
        if (!tag.StartsWith("MMFW "))
            return null;
        bool le = h[0x10] == 'I';
        Func<int, int> u16 = p => le ? h[p] | h[p + 1] << 8 : h[p] << 8 | h[p + 1];
        return new Neighbour { File = Path.GetFileName(path), Tag = tag.Substring(5), Id = u16(0x18), Count = u16(0x22) };
    }
}

public class ScriptArchive {
    const int HeaderSize = 0x24;

    readonly byte[] _data;
    readonly int[] _offsets;
    public readonly int ArchiveId;
    public int Version, StringScript, Unknown, IdOffset;
    public uint Base, Reach;
    public string[] TypeNames;
    public int[] TypeSizes;
    public readonly ScriptObject[] Objects;
    readonly Dictionary<string, int> _byName = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);
    public int Landed, None, BadRefs;

    int U16(int p) { return _data[p] | _data[p + 1] << 8; }
    uint U32(int p) { return (uint)(_data[p] | _data[p + 1] << 8 | _data[p + 2] << 16 | _data[p + 3] << 24); }

    public ScriptArchive(string path) {
        _data = System.IO.File.ReadAllBytes(path);
        if (_data.Length < HeaderSize || Encoding.ASCII.GetString(_data, 0, 16) != "MMFW Scripts\0\0\0\0")
            throw new ScriptFault("not an MMFW Scripts archive");
        if (_data[0x10] != 'I' || _data[0x11] != 'I' || U16(0x12) != 3)
            throw new ScriptFault("the marker at 0x10 is not II 03 00");
        ArchiveId = U16(0x18);
        int n = U16(0x22);
        long tableEnd = HeaderSize + 4L * (n + 1);
        if (tableEnd > _data.Length)
            throw new ScriptFault("the offset table runs past the file's end");
        _offsets = new int[n + 1];
        for (int i = 0; i <= n; i++) {
            uint o = U32(HeaderSize + 4 * i);
            if (o > _data.Length || (i > 0 && o < _offsets[i - 1]))
                throw new ScriptFault("offset " + i + " is out of order or past the file's end");
            _offsets[i] = (int)o;
        }
        if (_offsets[n] != _data.Length)
            throw new ScriptFault("the last offset is not the file size");
        if (n == 0 || _offsets[0] < tableEnd)
            throw new ScriptFault("no members, or member 0 starts inside the offset table");

        Objects = new ScriptObject[n];
        ReadBlock((int)tableEnd, _offsets[0], n);
    }

    void ReadBlock(int p, int end, int n) {
        Func<int, int> need = k => {
            if ((long)p + k > end)
                throw new ScriptFault("the block's field at 0x" + p.ToString("X") + " runs past its end 0x" + end.ToString("X"));
            return p;
        };
        need(2); Version = U16(p); p += 2;
        if (Version != 12)
            throw new ScriptFault("the block's version is " + Version + ", not 12");
        need(16);
        StringScript = (short)U16(p); Unknown = U16(p + 2);
        Base = U32(p + 4); Reach = U32(p + 8); IdOffset = U16(p + 12);
        int types = U16(p + 14);
        p += 16;
        need(2 * types);
        TypeSizes = new int[types];
        for (int t = 0; t < types; t++) { TypeSizes[t] = U16(p); p += 2; }
        TypeNames = ReadNames(ref p, end, "type");
        if (TypeNames.Length != types)
            throw new ScriptFault(TypeNames.Length + " type names for " + types + " types");
        need(4 * n);
        int counts = p; p += 4 * n;
        need(2 * n);
        int kinds = p; p += 2 * n;
        string[] names = ReadNames(ref p, end, "object");
        if (names.Length != n)
            throw new ScriptFault(names.Length + " object names for " + n + " members");
        if (p != end)
            throw new ScriptFault("the block ends at 0x" + p.ToString("X") + ", not at the first member 0x" + end.ToString("X"));
        if (Base + (long)Reach - 1 != n - 1)
            throw new ScriptFault("references reach objects " + Base + " to " + (Base + (long)Reach - 1) + ", but the last object is " + (n - 1));

        for (int i = 0; i < n; i++) {
            ScriptObject o = new ScriptObject {
                Index = i, Name = names[i], Records = U32(counts + 4 * i), TypeIndex = U16(kinds + 2 * i),
                Start = _offsets[i], Bytes = _offsets[i + 1] - _offsets[i]
            };
            Objects[i] = o;
            if (!_byName.ContainsKey(o.Name))
                _byName[o.Name] = i;
        }
        // Each object's type, for every object, before any size.
        foreach (ScriptObject o in Objects) {
            if (o.TypeIndex >= types)
                throw new ScriptFault("object " + o.Index + " (" + o.Name + ") has type " + o.TypeIndex + ", past the " + types + " types");
            o.Type = TypeNames[o.TypeIndex];
        }
    }

    string[] ReadNames(ref int p, int end, string what) {
        if ((long)p + 6 > end)
            throw new ScriptFault("the " + what + " names' header at 0x" + p.ToString("X") + " runs past the block");
        int count = U16(p);
        uint length = U32(p + 2);
        p += 6;
        if ((long)p + 4L * count + length > end)
            throw new ScriptFault("the " + count + " " + what + " names (" + length + " bytes) run past the block");
        int table = p, text = p + 4 * count;
        string[] r = new string[count];
        for (int i = 0; i < count; i++) {
            uint o = U32(table + 4 * i);
            int z = o < length ? Array.IndexOf(_data, (byte)0, text + (int)o, (int)(length - o)) : -1;
            if (z < 0)
                throw new ScriptFault(what + " name " + i + " at offset " + o + " doesn't end inside the names");
            r[i] = Encoding.Latin1.GetString(_data, text + (int)o, z - text - (int)o);
        }
        p = text + (int)length;
        return r;
    }

    // Check every member's size and strings, and hash it.
    public void CheckSizes() {
        foreach (ScriptObject o in Objects) {
            long records = (long)o.Records * TypeSizes[o.TypeIndex];
            if (records > o.Bytes) {
                o.Fault = o.Records + " records of " + TypeSizes[o.TypeIndex] + " bytes don't fit its " + o.Bytes + " bytes";
            } else if (records < o.Bytes) {
                if (o.Type != "Animation" && o.Type != "SceneSplashScreen")
                    o.Fault = (o.Bytes - records) + " bytes after its records, which a " + o.Type + " doesn't have";
                else
                    o.Strings = CountStrings(o.Start + (int)records, o.Start + o.Bytes, o);
                if (o.Fault == "" && o.Type == "Animation" && o.Strings != 1)
                    o.Fault = o.Strings + " strings after an Animation's records, not 1";
            } else if (o.Type == "Animation") {
                o.Fault = "an Animation without its name";
            }
            o.Md5 = Convert.ToHexString(MD5.HashData(new ReadOnlySpan<byte>(_data, o.Start, o.Bytes))).ToLowerInvariant();
        }
    }

    int CountStrings(int p, int end, ScriptObject o) {
        int n = 0;
        while (p < end) {
            int z = Array.IndexOf(_data, (byte)0, p, end - p);
            if (z < 0) { o.Fault = "a string after its records isn't NUL-ended"; return n; }
            if (z == p) { o.Fault = "an empty string after its records"; return n; }
            n++;
            p = z + 1;
        }
        return n;
    }

    public int Find(string name) {
        int i;
        return _byName.TryGetValue(name, out i) ? i : -1;
    }

    public byte[] Member(ScriptObject o) {
        byte[] b = new byte[o.Bytes];
        Array.Copy(_data, o.Start, b, 0, o.Bytes);
        return b;
    }

    // The mapped types: field offset, kind ("obj:<Type>" or "obj:", "pict",
    // "snd") for each reference. MummyApplication's 51 are all objects.
    public static readonly Dictionary<string, string[]> Refs = new Dictionary<string, string[]> {
        { "MainMenuScene", new[] { "0:pict", "4:snd", "8:snd", "12:snd", "16:obj:ThreeStateButton" } },
        { "ThreeStateButton", new[] { "10:pict", "14:pict", "18:pict" } },
        { "Picture", new[] { "0:pict" } },
        { "Sound", new[] { "0:snd" } },
        { "CursorSet", new[] { "0:obj:Cursor" } },
        { "Cursor", new[] { "12:obj:RawPicture/PictureList" } },
        { "RawPicture", new[] { "0:pict" } },
        { "PictureList", new[] { "0:pict" } },
        { "SoundScene", new[] { "0:pict", "4:snd", "8:snd", "12:snd", "16:obj:ThreeStateButton", "20:obj:Slider", "24:obj:Slider",
            "28:obj:Slider" } },
        { "Slider", new[] { "10:pict" } },
        { "SignInScene", new[] { "0:pict", "4:snd", "8:obj:ThreeStateButton", "12:obj:TextDisplay", "16:obj:SelectableTextDisplay",
            "20:obj:CharacterToLetterMap", "24:snd", "28:snd", "32:snd", "36:snd", "40:snd", "44:snd", "48:snd" } },
        { "Letter", new[] { "4:pict" } },
        { "TextDisplay", new[] { "6:obj:Letter" } },
        { "SelectableTextDisplay", new[] { "6:obj:Letter", "10:obj:Letter", "14:pict" } },
    };

    public static string[] RefsOf(string type) {
        if (type == "MummyApplication") {
            string[] r = new string[51];
            for (int k = 0; k < 51; k++)
                r[k] = (4 * k) + (k == 0x88 / 4 ? ":obj:MainMenuScene" : k == 0xBC / 4 ? ":obj:CursorSet" : ":obj:");
            return r;
        }
        string[] v;
        return Refs.TryGetValue(type, out v) ? v : null;
    }

    // What a reference names, or "" for none; a fault throws.
    public string Resolve(int v, string kind, List<Neighbour> near) {
        if (kind.StartsWith("obj")) {
            if (v == 0)
                return "";
            long g = v < 0 ? Base + (long)-(long)v - 1 : (long)v - 1;
            long id = g / 0x7FFF + IdOffset, index = g % 0x7FFF;
            if (id != ArchiveId)
                throw new ScriptFault("reference " + v + " is to archive ID " + id + ", not this one's " + ArchiveId);
            if (index >= Objects.Length)
                throw new ScriptFault("reference " + v + " is object " + index + ", past the last object " + (Objects.Length - 1));
            string want = kind.Substring(4);
            ScriptObject o = Objects[index];
            // "A/B": either type. Case File #1 names the cursors' frames PictureList.
            if (want != "" && Array.IndexOf(want.Split('/'), o.Type) < 0)
                throw new ScriptFault("reference " + v + " is object " + index + ", a " + o.Type + ", not a " + want);
            return "object " + index + " " + o.Name;
        }
        uint u = (uint)v;
        if (u == 0xFFFFFFFF)
            return "";
        int aid = (int)(u >> 16), member = (int)(u & 0xFFFF);
        string tag = kind == "pict" ? "Pictures" : "Sounds";
        foreach (Neighbour a in near)
            if (a.Tag == tag && a.Id == aid) {
                if (member >= a.Count)
                    throw new ScriptFault("resource 0x" + u.ToString("X8") + " is member " + member + " of " + a.File + ", which has " + a.Count);
                return a.File + " " + member;
            }
        throw new ScriptFault("resource 0x" + u.ToString("X8") + ": no " + tag + " archive with ID " + aid + " in the folder");
    }

    public int Field(ScriptObject o, int record, int offset) {
        return (int)U32(o.Start + record * TypeSizes[o.TypeIndex] + offset);
    }

    public int Field16(ScriptObject o, int record, int offset) {
        return (short)U16(o.Start + record * TypeSizes[o.TypeIndex] + offset);
    }

    // The object a reference names, or -1 for none (call after CheckRefs()).
    public int ObjectOf(int v) {
        if (v == 0)
            return -1;
        long g = v < 0 ? Base + (long)-(long)v - 1 : (long)v - 1;
        return (int)(g % 0x7FFF);
    }

    // One row for each record of each CursorSet: the cursor's fields and its
    // frames (WP-152). Faulted objects are skipped; their fault is reported.
    public List<string[]> CursorRows(List<Neighbour> near) {
        List<string[]> rows = new List<string[]>();
        foreach (ScriptObject set in Objects) {
            if (set.Type != "CursorSet" || set.Fault != "")
                continue;
            for (int r = 0; r < set.Records; r++) {
                int ci = ObjectOf(Field(set, r, 0));
                if (ci < 0 || Objects[ci].Fault != "")
                    continue;
                ScriptObject c = Objects[ci];
                int fi = ObjectOf(Field(c, 0, 12));
                List<string> frames = new List<string>();
                if (fi >= 0 && Objects[fi].Fault == "")
                    for (int k = 0; k < Objects[fi].Records; k++)
                        frames.Add(Resolve(Field(Objects[fi], k, 0), "pict", near));
                rows.Add(new string[] { set.Name, Field(c, 0, 0).ToString(), ci.ToString(), c.Name,
                    Field16(c, 0, 4).ToString(), Field16(c, 0, 6).ToString(), Field(c, 0, 8).ToString(),
                    "0x" + ((uint)Field(c, 0, 16)).ToString("X8"), frames.Count.ToString(), string.Join("|", frames) });
            }
        }
        return rows;
    }

    // An Animation's steps as text, one a step (WP-153): op 7 and op 9 name
    // their picture or sound "<archive> <member>", op 10 gives its key, and
    // every other op its four s16s. The MD5 is of these lines joined by \n.
    public string[] StepLines(ScriptObject o, List<Neighbour> near) {
        string[] lines = new string[o.Records];
        for (int k = 0; k < o.Records; k++) {
            int op = Field16(o, k, 0) & 0xFFFF;
            if (op == 7 || op == 9) {
                string r;
                try { r = Resolve(Field(o, k, 2), op == 7 ? "pict" : "snd", near); }
                catch (ScriptFault) { r = "0x" + ((uint)Field(o, k, 2)).ToString("X8"); }
                lines[k] = op + " " + (r == "" ? "none" : r);
            } else if (op == 10) {
                lines[k] = op + " " + Field(o, k, 2);
            } else {
                lines[k] = op + " " + Field16(o, k, 2) + " " + Field16(o, k, 4) + " " + Field16(o, k, 6) + " " + Field16(o, k, 8);
            }
        }
        return lines;
    }

    // Check an Animation's steps as Jinx's player reads them (0x406570) and
    // its runner runs them (0x406DA0). Returns what is wrong, or "".
    public string CheckAnimation(ScriptObject o, List<Neighbour> near, out int sprites, out int channels, out List<int> labels) {
        sprites = channels = 0;
        labels = new List<int>();
        if (TypeSizes[o.TypeIndex] != 10)
            return "an Animation's steps are " + TypeSizes[o.TypeIndex] + " bytes, not 10";
        if (o.Records < 4)
            return o.Records + " steps, fewer than the 4 of the header";
        for (int k = 0; k < 4; k++)
            if ((Field16(o, k, 0) & 0xFFFF) != k)
                return "step " + k + " is op " + (Field16(o, k, 0) & 0xFFFF) + ", not the header's op " + k;
        sprites = Field16(o, 1, 2);
        channels = Field16(o, 2, 2);
        if (sprites < 0 || sprites > 255 || channels < 0 || channels > 16)
            return "the header's " + sprites + " sprites and " + channels + " channels are out of range";
        for (int k = 4; k < o.Records; k++)
            if ((Field16(o, k, 0) & 0xFFFF) == 5 && Field16(o, k, 2) != 0 && !labels.Contains(Field16(o, k, 2)))
                labels.Add(Field16(o, k, 2));
        for (int k = 4; k < o.Records; k++) {
            int op = Field16(o, k, 0) & 0xFFFF;
            int a = Field16(o, k, 2), b = Field16(o, k, 4), d = Field16(o, k, 8);
            string at = "step " + k + ": ";
            if (op < 5 || op > 15)
                return at + "op " + op + ", which the runner doesn't have (5-15)";
            if (op == 5 && d < 0 && -d - 1 >= channels)
                return at + "a frame repeated until channel " + (-d - 1) + " stops, but there are " + channels + " channels";
            if (op == 6 && (a < 0 || a >= sprites))
                return at + "sprite " + a + ", but there are " + sprites;
            if ((op == 8 || op == 12) && (a < 0 || a >= channels))
                return at + "channel " + a + ", but there are " + channels;
            if (op == 7 || op == 9) {
                try { Resolve(Field(o, k, 2), op == 7 ? "pict" : "snd", near); }
                catch (ScriptFault e) { return at + e.Message; }
            }
            // A jump to a label no frame has isn't a fault: the search
            // (0x406C00) runs past the last step, so the animation ends.
            int target = op == 11 ? a : op == 12 ? b : 0;
            if ((op == 11 || op == 12) && target != -1 && !labels.Contains(target))
                EndJumps.Add(o.Index + " " + o.Name + " step " + k + ": label " + target);
        }
        if (!labels.Contains(32767))
            return "no frame has the end label 32767";
        return "";
    }

    // One row for each Animation that passes (WP-153); each one that fails
    // is added to AnimFaults.
    public List<string> AnimFaults = new List<string>();
    public List<string> EndJumps = new List<string>();
    public List<string[]> AnimationRows(List<Neighbour> near) {
        List<string[]> rows = new List<string[]>();
        foreach (ScriptObject o in Objects) {
            if (o.Type != "Animation" || o.Fault != "")
                continue;
            int sprites, channels;
            List<int> labels;
            string fault = CheckAnimation(o, near, out sprites, out channels, out labels);
            if (fault != "") {
                AnimFaults.Add(o.Index + " " + o.Name + ": " + fault);
                continue;
            }
            string text = string.Join("\n", StepLines(o, near));
            string md5 = Convert.ToHexString(MD5.HashData(Encoding.ASCII.GetBytes(text))).ToLowerInvariant();
            rows.Add(new string[] { o.Index.ToString(), o.Name, o.Records.ToString(), sprites.ToString(), channels.ToString(),
                string.Join("|", labels), md5 });
        }
        return rows;
    }

    // The record sizes the readers of the Sound scene's types assume (WP-154).
    public static readonly Dictionary<string, int> Sizes = new Dictionary<string, int> {
        { "SoundScene", 32 }, { "Slider", 18 },
        // And the Sign In scene's (WP-155).
        { "SignInScene", 56 }, { "Letter", 8 }, { "TextDisplay", 10 }, { "SelectableTextDisplay", 22 }, { "CharacterToLetterMap", 6 },
    };

    static string Md5Of(string text) {
        return Convert.ToHexString(MD5.HashData(Encoding.ASCII.GetBytes(text))).ToLowerInvariant();
    }

    // Whether Letter object fi has a record for letter id; a font that isn't
    // a passing Letter has its own fault, so it is skipped.
    bool FontHas(int fi, uint id) {
        if (fi < 0 || Objects[fi].Type != "Letter" || Objects[fi].Fault != "")
            return true;
        for (int r = 0; r < Objects[fi].Records; r++)
            if ((uint)Field(Objects[fi], r, 0) == id)
                return true;
        return false;
    }

    // One line for each SignInScene, Letter, TextDisplay, SelectableTextDisplay
    // and CharacterToLetterMap (WP-155), after CheckRefs(), as the engine logs
    // it at resource level 3: "<Index> <Name> <Type> <fields>". A scene whose
    // map types a letter with no button (the space aside, which button 5
    // types), or one a font of its name or list lacks, gets a fault. Faulted
    // objects get no line.
    public List<string[]> SignInRows(List<Neighbour> near) {
        List<string[]> rows = new List<string[]>();
        foreach (ScriptObject o in Objects) {
            if (o.Fault != "")
                continue;
            string text;
            if (o.Type == "Letter") {
                if (o.Records == 0) {
                    o.Fault = "no letters";
                    continue;
                }
                List<string> lines = new List<string>();
                uint low = uint.MaxValue, high = 0;
                for (int r = 0; r < o.Records; r++) {
                    uint id = (uint)Field(o, r, 0);
                    lines.Add(id + " " + Named(Field(o, r, 4), "pict", near));
                    low = Math.Min(low, id);
                    high = Math.Max(high, id);
                }
                text = o.Records + " letters, IDs " + low + " to " + high + ", md5 " + Md5Of(string.Join("\n", lines));
            } else if (o.Type == "TextDisplay") {
                if (o.Records != 1) {
                    o.Fault = o.Records + " records, not 1";
                    continue;
                }
                text = "layer " + (Field16(o, 0, 0) & 0xFFFF) + " at (" + Field16(o, 0, 2) + ", " + Field16(o, 0, 4) + ") font " +
                    Named(Field(o, 0, 6), "obj:Letter", near);
            } else if (o.Type == "SelectableTextDisplay") {
                text = o.Records + " rows";
                for (int r = 0; r < o.Records; r++)
                    text += (r > 0 ? ";" : ":") + " layer " + (Field16(o, r, 0) & 0xFFFF) + " at (" + Field16(o, r, 2) + ", " + Field16(o, r, 4) +
                        ") font " + Named(Field(o, r, 6), "obj:Letter", near) + " highlight " + Named(Field(o, r, 10), "obj:Letter", near) +
                        " bar " + Named(Field(o, r, 14), "pict", near) + " at (" + Field16(o, r, 18) + ", " + Field16(o, r, 20) + ")";
            } else if (o.Type == "CharacterToLetterMap") {
                List<string> lines = new List<string>();
                for (int r = 0; r < o.Records; r++)
                    lines.Add(Member(o)[r * 6] + " " + (uint)Field(o, r, 2));
                text = o.Records + " characters, md5 " + Md5Of(string.Join("\n", lines));
            } else if (o.Type == "SignInScene") {
                if (o.Records != 1) {
                    o.Fault = o.Records + " records, not 1";
                    continue;
                }
                // Each letter the map types: a button, and a picture in each font.
                int bi = ObjectOf(Field(o, 0, 8)), ni = ObjectOf(Field(o, 0, 12)), li = ObjectOf(Field(o, 0, 16)), mi = ObjectOf(Field(o, 0, 20));
                List<uint> buttonIds = new List<uint>();
                if (bi >= 0)
                    for (int r = 0; r < Objects[bi].Records; r++)
                        buttonIds.Add((uint)Field(Objects[bi], r, 0));
                List<int> fonts = new List<int>();
                List<string> fontNames = new List<string>();
                if (ni >= 0 && Objects[ni].Fault == "") {
                    fonts.Add(ObjectOf(Field(Objects[ni], 0, 6)));
                    fontNames.Add("the name's font");
                }
                if (li >= 0 && Objects[li].Fault == "")
                    for (int r = 0; r < Objects[li].Records; r++) {
                        fonts.Add(ObjectOf(Field(Objects[li], r, 6)));
                        fontNames.Add("list row " + r + "'s fonts");
                        fonts.Add(ObjectOf(Field(Objects[li], r, 10)));
                        fontNames.Add("list row " + r + "'s fonts");
                    }
                string fault = "";
                if (mi >= 0)
                    for (int r = 0; r < Objects[mi].Records && fault == ""; r++) {
                        byte c = Member(Objects[mi])[r * 6];
                        uint id = (uint)Field(Objects[mi], r, 2);
                        string letter = "character " + c + ", letter " + id + ",";
                        if (id != 42 && !buttonIds.Contains(id))
                            fault = letter + " has no button";
                        for (int k = 0; k < fonts.Count && fault == ""; k++)
                            if (!FontHas(fonts[k], id))
                                fault = letter + " isn't in " + fontNames[k];
                    }
                if (fault != "") {
                    o.Fault = fault;
                    continue;
                }
                List<string> lines = new List<string>();
                for (int k = 0; k < 6; k++)
                    lines.Add(Named(Field(o, 0, 28 + 4 * k), "snd", near));
                text = "background " + Named(Field(o, 0, 0), "pict", near) + " music " + Named(Field(o, 0, 4), "snd", near) +
                    " buttons " + Named(Field(o, 0, 8), "obj:ThreeStateButton", near) + " name " + Named(Field(o, 0, 12), "obj:TextDisplay", near) +
                    " list " + Named(Field(o, 0, 16), "obj:SelectableTextDisplay", near) + " letters " +
                    Named(Field(o, 0, 20), "obj:CharacterToLetterMap", near) + " click " + Named(Field(o, 0, 24), "snd", near) +
                    " lines " + string.Join(", ", lines) + " idle " + (uint)Field(o, 0, 52);
            } else {
                continue;
            }
            rows.Add(new string[] { o.Index.ToString(), o.Name, o.Type, text });
        }
        return rows;
    }

    // A reference as a line names it: "none", or what Resolve() gives.
    string Named(int v, string kind, List<Neighbour> near) {
        string r = Resolve(v, kind, near);
        return r == "" ? "none" : r;
    }

    // One line for each SoundScene and Slider (WP-154), after CheckRefs(),
    // as the engine logs it at resource level 3: "<Index> <Name> <fields>".
    // A slider's groove must be level and run left to right (0x433420 holds
    // the knob between its ends, and 0x4334C0 divides by their distance);
    // one that isn't gets a fault. Faulted objects get no line.
    public List<string[]> SoundRows(List<Neighbour> near) {
        List<string[]> rows = new List<string[]>();
        foreach (ScriptObject o in Objects) {
            if ((o.Type != "Slider" && o.Type != "SoundScene") || o.Fault != "")
                continue;
            if (o.Records != 1) {
                o.Fault = o.Records + " records, not 1";
                continue;
            }
            string text;
            if (o.Type == "Slider") {
                int x0 = Field16(o, 0, 2), y0 = Field16(o, 0, 4), x1 = Field16(o, 0, 6), y1 = Field16(o, 0, 8);
                if (y0 != y1 || x1 <= x0) {
                    o.Fault = "the groove from (" + x0 + ", " + y0 + ") to (" + x1 + ", " + y1 + ") isn't level and left to right";
                    continue;
                }
                text = "layer " + (Field16(o, 0, 0) & 0xFFFF) + " from (" + x0 + ", " + y0 + ") to (" + x1 + ", " + y1 + ") knob " +
                    Named(Field(o, 0, 10), "pict", near) + " cursor " + (uint)Field(o, 0, 14);
            } else {
                text = "background " + Named(Field(o, 0, 0), "pict", near) + " music " + Named(Field(o, 0, 4), "snd", near) +
                    " effects " + Named(Field(o, 0, 8), "snd", near) + " dialog " + Named(Field(o, 0, 12), "snd", near) +
                    " buttons " + Named(Field(o, 0, 16), "obj:ThreeStateButton", near) + " sliders " +
                    Named(Field(o, 0, 20), "obj:Slider", near) + ", " + Named(Field(o, 0, 24), "obj:Slider", near) + ", " +
                    Named(Field(o, 0, 28), "obj:Slider", near);
            }
            rows.Add(new string[] { o.Index.ToString(), o.Name, o.Type, text });
        }
        return rows;
    }

    // Check the references of every mapped object, after CheckSizes().
    public void CheckRefs(List<Neighbour> near) {
        foreach (ScriptObject o in Objects) {
            string[] refs = RefsOf(o.Type);
            if (refs == null || o.Fault != "")
                continue;
            int size;
            if (Sizes.TryGetValue(o.Type, out size) && TypeSizes[o.TypeIndex] != size) {
                o.Fault = "a " + o.Type + " of " + TypeSizes[o.TypeIndex] + " bytes, not " + size;
                BadRefs++;
                continue;
            }
            for (int r = 0; r < o.Records && o.Fault == ""; r++)
                foreach (string f in refs) {
                    int colon = f.IndexOf(':');
                    int off = int.Parse(f.Substring(0, colon));
                    try {
                        if (Resolve(Field(o, r, off), f.Substring(colon + 1), near) == "") None++; else Landed++;
                    } catch (ScriptFault e) {
                        o.Fault = "record " + r + " at " + off + ": " + e.Message;
                        BadRefs++;
                        break;
                    }
                }
        }
    }
}

}
'@

function Get-ScriptFiles([string[]]$paths) {
    foreach ($p in $paths) {
        $item = Get-Item -LiteralPath $p
        if ($item.PSIsContainer) {
            Get-ChildItem -LiteralPath $item.FullName -File | Where-Object Extension -EQ '.mms' | Sort-Object Name
        } else {
            $item
        }
    }
}

function Get-Neighbours($file) {
    $list = [System.Collections.Generic.List[TerraGlyph151.Neighbour]]::new()
    foreach ($f in Get-ChildItem -LiteralPath $file.DirectoryName -File | Where-Object { $_.Extension -match '^\.mm[apf]$' }) {
        $n = [TerraGlyph151.Neighbour]::Read($f.FullName)
        if ($n) { $list.Add($n) }
    }
    , $list
}

function Format-Object($o) {
    [pscustomobject]@{
        Index   = $o.Index
        Name    = $o.Name
        Type    = $o.Type
        Records = $o.Records
        Bytes   = $o.Bytes
        Strings = $o.Strings
        Md5     = if ($o.Fault) { 'FAIL' } else { $o.Md5 }
    }
}

function Show-Fields($a, $o, $near) {
    $name = { param($v, $kind) try { $r = $a.Resolve($v, $kind, $near); if ($r) { $r } else { 'none' } } catch { "BAD: $($_.Exception.InnerException.Message)" } }
    if ($o.Type -eq 'Animation') {
        # The steps as the runner reads them, each frame with its label (WP-153).
        $sprites = 0; $channels = 0; $labels = $null
        $fault = $a.CheckAnimation($o, $near, [ref]$sprites, [ref]$channels, [ref]$labels)
        Write-Host "  $($o.Records) steps, $sprites sprites, $channels channels; labels $($labels -join ', ')"
        if ($fault) { Write-Host "  FAIL: $fault"; $script:AnimFault = $true }
        $opNames = @{ 0 = 'header'; 1 = 'sprites'; 2 = 'channels'; 3 = 'header'; 5 = 'frame'; 6 = 'sprite'; 7 = 'picture'; 8 = 'channel'
            9 = 'sound'; 10 = 'key'; 11 = 'goto'; 12 = 'goto if idle'; 13 = 'flag'; 14 = 'nothing'; 15 = 'nothing' }
        $lines = $a.StepLines($o, $near)
        for ($k = 0; $k -lt $lines.Count; $k++) {
            $op = $a.Field16($o, $k, 0) -band 0xFFFF
            $label = if ($op -eq 5 -and $a.Field16($o, $k, 2) -ne 0) { "label $($a.Field16($o, $k, 2))" } else { '' }
            $what = if ($opNames.ContainsKey($op)) { $opNames[$op] } else { 'UNKNOWN' }
            Write-Host ('  {0,4}  {1,-12} {2,-28} {3}' -f $k, $what, $lines[$k], $label)
        }
        return
    }
    for ($r = 0; $r -lt $o.Records; $r++) {
        if ($o.Records -gt 1) { Write-Host "record ${r}:" }
        switch ($o.Type) {
            'MummyApplication' {
                for ($k = 0; $k -lt 51; $k++) {
                    $v = $a.Field($o, $r, 4 * $k)
                    Write-Host ('  0x{0:X2}  {1,6}  {2}' -f (4 * $k), $v, (& $name $v 'obj:'))
                }
            }
            'MainMenuScene' {
                Write-Host "  background  $(& $name ($a.Field($o, $r, 0)) 'pict')"
                Write-Host "  music       $(& $name ($a.Field($o, $r, 4)) 'snd')"
                Write-Host "  sound       $(& $name ($a.Field($o, $r, 8)) 'snd')"
                Write-Host "  sound       $(& $name ($a.Field($o, $r, 12)) 'snd')"
                Write-Host "  buttons     $(& $name ($a.Field($o, $r, 16)) 'obj:ThreeStateButton')"
            }
            'ThreeStateButton' {
                Write-Host ('  id {0}  layer {1}  at ({2}, {3})  cursor 0x{4:X}' -f $a.Field($o, $r, 0), ($a.Field16($o, $r, 4) -band 0xFFFF),
                    $a.Field16($o, $r, 6), $a.Field16($o, $r, 8), $a.Field($o, $r, 22))
                Write-Host "  at rest     $(& $name ($a.Field($o, $r, 10)) 'pict')"
                Write-Host "  pressed     $(& $name ($a.Field($o, $r, 14)) 'pict')"
                Write-Host "  under mouse $(& $name ($a.Field($o, $r, 18)) 'pict')"
            }
            'Picture' {
                Write-Host ('  {0}  at ({1}, {2})  layer {3}' -f (& $name ($a.Field($o, $r, 0)) 'pict'), $a.Field16($o, $r, 4),
                    $a.Field16($o, $r, 6), ($a.Field16($o, $r, 8) -band 0xFFFF))
            }
            'Sound' {
                Write-Host "  $(& $name ($a.Field($o, $r, 0)) 'snd')"
            }
            'CursorSet' {
                Write-Host "  $(& $name ($a.Field($o, $r, 0)) 'obj:Cursor')"
            }
            'Cursor' {
                Write-Host ('  id {0}  hotspot ({1}, {2})  frame time {3}  0x10 0x{4:X8}' -f $a.Field($o, $r, 0), $a.Field16($o, $r, 4),
                    $a.Field16($o, $r, 6), $a.Field($o, $r, 8), $a.Field($o, $r, 16))
                Write-Host "  pictures    $(& $name ($a.Field($o, $r, 12)) 'obj:RawPicture/PictureList')"
            }
            { $_ -in 'RawPicture', 'PictureList' } {
                Write-Host "  $(& $name ($a.Field($o, $r, 0)) 'pict')"
            }
            'SoundScene' {
                Write-Host "  background  $(& $name ($a.Field($o, $r, 0)) 'pict')"
                Write-Host "  0x04        $(& $name ($a.Field($o, $r, 4)) 'snd') (not read: music by analogy, none plays)"
                Write-Host "  effects     $(& $name ($a.Field($o, $r, 8)) 'snd')"
                Write-Host "  dialog      $(& $name ($a.Field($o, $r, 12)) 'snd')"
                Write-Host "  buttons     $(& $name ($a.Field($o, $r, 16)) 'obj:ThreeStateButton')"
                Write-Host "  music       $(& $name ($a.Field($o, $r, 20)) 'obj:Slider')"
                Write-Host "  dialog      $(& $name ($a.Field($o, $r, 24)) 'obj:Slider')"
                Write-Host "  effects     $(& $name ($a.Field($o, $r, 28)) 'obj:Slider')"
            }
            'Slider' {
                Write-Host ('  layer {0} (not read)  groove ({1}, {2}) to ({3}, {4})  cursor {5}' -f ($a.Field16($o, $r, 0) -band 0xFFFF),
                    $a.Field16($o, $r, 2), $a.Field16($o, $r, 4), $a.Field16($o, $r, 6), $a.Field16($o, $r, 8), $a.Field($o, $r, 14))
                Write-Host "  knob        $(& $name ($a.Field($o, $r, 10)) 'pict')"
            }
            'SignInScene' {
                $lineNames = 'opening line', 'name prompt', 'done prompt', 'saved-game prompt', "Play's line", "Quit's line"
                Write-Host "  background  $(& $name ($a.Field($o, $r, 0)) 'pict')"
                Write-Host "  music       $(& $name ($a.Field($o, $r, 4)) 'snd') (on the first Sign In)"
                Write-Host "  buttons     $(& $name ($a.Field($o, $r, 8)) 'obj:ThreeStateButton')"
                Write-Host "  name        $(& $name ($a.Field($o, $r, 12)) 'obj:TextDisplay')"
                Write-Host "  list        $(& $name ($a.Field($o, $r, 16)) 'obj:SelectableTextDisplay')"
                Write-Host "  letters     $(& $name ($a.Field($o, $r, 20)) 'obj:CharacterToLetterMap')"
                Write-Host "  click       $(& $name ($a.Field($o, $r, 24)) 'snd')"
                for ($k = 0; $k -lt 6; $k++) {
                    Write-Host ('  0x{0:X2}        {1}, {2}' -f (28 + 4 * $k), (& $name ($a.Field($o, $r, 28 + 4 * $k)) 'snd'), $lineNames[$k])
                }
                Write-Host "  idle        $([uint32]$a.Field($o, $r, 52)) ms"
            }
            'Letter' {
                Write-Host "  letter $([uint32]$a.Field($o, $r, 0))  $(& $name ($a.Field($o, $r, 4)) 'pict')"
            }
            'TextDisplay' {
                Write-Host ('  layer {0}  at ({1}, {2})  font {3}' -f ($a.Field16($o, $r, 0) -band 0xFFFF), $a.Field16($o, $r, 2), $a.Field16($o, $r, 4),
                    (& $name ($a.Field($o, $r, 6)) 'obj:Letter'))
            }
            'SelectableTextDisplay' {
                Write-Host ('  layer {0}  at ({1}, {2})' -f ($a.Field16($o, $r, 0) -band 0xFFFF), $a.Field16($o, $r, 2), $a.Field16($o, $r, 4))
                Write-Host "  font        $(& $name ($a.Field($o, $r, 6)) 'obj:Letter')"
                Write-Host "  highlight   $(& $name ($a.Field($o, $r, 10)) 'obj:Letter')"
                Write-Host ('  bar         {0}  at ({1}, {2})' -f (& $name ($a.Field($o, $r, 14)) 'pict'), $a.Field16($o, $r, 18), $a.Field16($o, $r, 20))
            }
            'CharacterToLetterMap' {
                $c = $a.Member($o)[$r * 6]
                Write-Host ("  '{0}' ({1})  letter {2}  byte 1 {3} (not read)" -f [char]$c, $c, [uint32]$a.Field($o, $r, 2), $a.Member($o)[$r * 6 + 1])
            }
            'QuitScene' {
                Write-Host "  background  $(& $name ($a.Field($o, $r, 0)) 'pict')"
                Write-Host "  0x04        $(& $name ($a.Field($o, $r, 4)) 'snd') (not read)"
                Write-Host "  buttons     $(& $name ($a.Field($o, $r, 8)) 'obj:ThreeStateButton')"
                Write-Host "  animation   $(& $name ($a.Field($o, $r, 12)) 'obj:Animation')"
                Write-Host "  Yes goes to scene $($a.Field($o, $r, 16))"
            }
            default {
                $size = $a.TypeSizes[$o.TypeIndex]
                $bytes = $a.Member($o)
                Write-Host ('  ' + (($bytes[($r * $size)..($r * $size + $size - 1)] | ForEach-Object { '{0:x2}' -f $_ }) -join ' '))
            }
        }
    }
}

$signInTypes = 'SignInScene', 'Letter', 'TextDisplay', 'SelectableTextDisplay', 'CharacterToLetterMap'
$files = @(Get-ScriptFiles $Path)
if ($files.Count -eq 0) {
    Write-Error 'No MMFW Scripts archive (*.mms) found.' -ErrorAction Continue
    exit 2
}

if ($Name) {
    foreach ($f in $files) {
        $a = [TerraGlyph151.ScriptArchive]::new($f.FullName)
        $i = $a.Find($Name)
        if ($i -lt 0) { continue }
        $near = Get-Neighbours $f
        $a.CheckSizes()
        $a.CheckRefs($near)
        $null = $a.SoundRows($near)
        $null = $a.SignInRows($near)
        $o = $a.Objects[$i]
        Write-Host "$($f.Name):"
        Format-Object $o | Format-Table -AutoSize | Out-String -Width 200 | Write-Host
        if ($o.Fault) {
            Write-Host "FAIL $($f.Name) $($o.Index) $($o.Name): $($o.Fault)"
            exit 1
        }
        Show-Fields $a $o $near
        if ($script:AnimFault) { exit 1 }
        exit 0
    }
    Write-Error "No object named $Name." -ErrorAction Continue
    exit 2
}

if ($OutDir -and -not $NoCsv) { New-Item -ItemType Directory -Force -Path $OutDir | Out-Null }
$bad = 0
$rows = foreach ($f in $files) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    try {
        $a = [TerraGlyph151.ScriptArchive]::new($f.FullName)
    } catch {
        $e = $_.Exception
        while ($e.InnerException) { $e = $e.InnerException }
        Write-Host "FAIL $($f.Name): $($e.Message)"
        $bad++
        continue
    }
    $near = Get-Neighbours $f
    $a.CheckSizes()
    $a.CheckRefs($near)
    $cursors = $a.CursorRows($near)
    $anims = $a.AnimationRows($near)
    $sound = $a.SoundRows($near)
    $signIn = $a.SignInRows($near)
    $sw.Stop()
    $failed = @($a.Objects | Where-Object Fault)
    foreach ($o in $failed) { Write-Host "FAIL $($f.Name) $($o.Index) $($o.Name): $($o.Fault)" }
    foreach ($x in $a.AnimFaults) { Write-Host "FAIL $($f.Name) $x" }
    foreach ($x in $a.EndJumps) { Write-Host "note $($f.Name) $x, which no frame has, so the animation ends there" }
    $bad += $failed.Count + $a.AnimFaults.Count
    if (-not $NoCsv) {
        $dir = if ($OutDir) { $OutDir } else { $f.DirectoryName }
        $a.Objects | ForEach-Object { Format-Object $_ } |
            Export-Csv -LiteralPath (Join-Path $dir ($f.Name + '.scripts.csv')) -NoTypeInformation -Encoding utf8
        $cursors | ForEach-Object {
            [pscustomobject]@{ Set = $_[0]; Id = [int]$_[1]; Object = [int]$_[2]; Name = $_[3]; HotX = [int]$_[4]; HotY = [int]$_[5]
                Time = [int]$_[6]; Field10 = $_[7]; Frames = [int]$_[8]; Pictures = $_[9] }
        } | Export-Csv -LiteralPath (Join-Path $dir ($f.Name + '.cursors.csv')) -NoTypeInformation -Encoding utf8
        $anims | ForEach-Object {
            [pscustomobject]@{ Index = [int]$_[0]; Name = $_[1]; Steps = [int]$_[2]; Sprites = [int]$_[3]; Channels = [int]$_[4]
                Labels = $_[5]; Md5 = $_[6] }
        } | Export-Csv -LiteralPath (Join-Path $dir ($f.Name + '.animations.csv')) -NoTypeInformation -Encoding utf8
        $sound | ForEach-Object {
            [pscustomobject]@{ Index = [int]$_[0]; Name = $_[1]; Type = $_[2]; Fields = $_[3] }
        } | Export-Csv -LiteralPath (Join-Path $dir ($f.Name + '.sound.csv')) -NoTypeInformation -Encoding utf8
        $signIn | ForEach-Object {
            [pscustomobject]@{ Index = [int]$_[0]; Name = $_[1]; Type = $_[2]; Fields = $_[3] }
        } | Export-Csv -LiteralPath (Join-Path $dir ($f.Name + '.signin.csv')) -NoTypeInformation -Encoding utf8
    }
    $used = @($a.Objects | Select-Object -ExpandProperty TypeIndex -Unique).Count
    [pscustomobject]@{
        Archive  = $f.Name
        Objects  = $a.Objects.Count
        Types    = $a.TypeNames.Count
        Used     = $used
        Base     = $a.Base
        Strings  = @($a.Objects | Where-Object Strings -GT 0).Count
        Landed   = $a.Landed
        None     = $a.None
        Failed   = $failed.Count
        Cursors  = $cursors.Count
        Anims    = "$($anims.Count)/$(@($a.Objects | Where-Object Type -EQ 'Animation').Count)"
        Sound    = "$($sound.Count)/$(@($a.Objects | Where-Object { $_.Type -in 'Slider', 'SoundScene' }).Count)"
        SignIn   = "$($signIn.Count)/$(@($a.Objects | Where-Object { $_.Type -in $signInTypes }).Count)"
        Seconds  = [Math]::Round($sw.Elapsed.TotalSeconds, 1)
    }
}
$rows | Format-Table -Property * -AutoSize | Out-String -Width 200 | Write-Host
Write-Host "$($files.Count) archive(s), $bad fault(s)"
if ($bad -gt 0) { exit 1 }
exit 0
