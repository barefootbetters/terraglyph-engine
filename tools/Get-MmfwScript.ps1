<#
.SYNOPSIS
    Read the objects of TerraGlyph Gen 2/3 MMFW Scripts archives (.mms) and
    check each one (WP-151; the cursors since WP-152). Replays a mystery
    from its seeds (WP-156).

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
         SelectableTextDisplay since WP-155; LevelScene, ClueList,
         ClueInformation and SuspectList since WP-156). An object field must
         land on an object of the expected type, and a picture or sound
         field on a member of an archive in the same folder. Since WP-160 a
         clue's three pictures, its text and its voice, and a suspect's
         voice, are read as those, and each must land;
      8. each Slider's groove: level, and running left to right (WP-154);
      9. each SignInScene's letters: every one its map types has a button
         (but the space, which button 5 types), and a picture in its name's
         font and each list row's two fonts (WP-155);
     10. each ClueList (WP-156): every clue checks, every suspect has a
         SuspectInformation, there is one final clue (suspect 5), and at
         each level every suspect has enough clues of its own (4 at Spooky,
         3 above) and of the others (the rest of the 5);
     11. the rooms' 17 types (WP-157), in Jinx and Activity Challenge only
         (Case File #1 lays them out its own way): each record's tag or op
         and its value, the sequences' value ops after their ops, the
         avatars' tags, mouths, rest label and mouth sprite, the logic
         statements' comparisons, and each room's sequence IDs in its sets
         and its sequences' avatars among those it places;
     12. the clicks' (WP-158): each Dialog's sounds land; each
         CharacterWithSound's sound lands and its avatar is placed in each
         room that names it; ops 13's and 14's IDs are a still picture or
         animation of a room whose sets hold the sequence (one that some of
         those rooms lack is noted); an exit with no sequences in its
         room's exit set is noted, as it leaves at once;
     13. the toolbar's 8 types (WP-159), Gen 2 only: each record's size and
         references, a ToolbarScene's tags, a ToolbarData's tick and step,
         and each InventoryData's item cursor (0x8A + the item) in the
         application's cursor set. Since WP-159 an Avatar's tag 7 and a
         PictureObject's and an ExitMolecule's hint are read as sounds;
     14. each SuspectsAndCluesScene (WP-160): its pictures, sounds, buttons
         and two lists of idle lines land, neither list is empty, its idle
         time is above 0, it has buttons 0 (done) and 6 to 11 (the clues),
         and each suspect's button is one of its buttons;
     15. each DiaryScene (WP-163): its three object fields land on a
         ThreeStateButton list, an AnimationInstance and a PageSetList, its
         buttons are IDs 0 and 1, and each page's label is one its
         animation's frames carry;
     16. each GenericScene (WP-167), Gen 2 only: one record, its field
         landing on a CommonInteractionScene. And in check 11, each op 17's
         and 18's ID (0x438320, 0x438420: a sequence added to, or taken
         from, the room's idle list) is a sequence in the sets of every
         room whose sets hold the sequence.
     17. the Town's (WP-168), Gen 2 only: in check 11, each op 6's ID
         (0x440740, 0x437D20: an animation object sent to a label) is an
         AnimationObject of every room whose sets hold the sequence, and
         each room's tag 7 (0x43E6B0: the clickables' sequence by chance),
         if it isn't -1, is a sequence of its sets; each
         CommonApplicationData's three chances (offsets 4, 8 and 12, read
         by 0x43C650 and picked by level by 0x43CFE0) are 0 to 100.
     18. the Pizzeria's (WP-169), Gen 2 only: each op 7's and op 8's item
         (0x401EC0, 0x4020C0: given, taken), and each LogicStatement's tag
         1, 6 and 7 value (0x437550: in hand, held, not held), is an
         InventoryData's; and in check 11, each op 2's label (0x441A10,
         the next step's op 3) is one a frame of its avatar's animation
         has, in every room whose sets hold the sequence.
     19. the Souvenir shop's (WP-170), Gen 2 only, in check 11: each
         Clickable's click labels, 2 to its count + 1 (0x43E6B0,
         0x431CF0), are ones a frame of its animation has; and each
         LogicStatement's tag 3 value (0x437550: the picture or animation
         clicked) is the ID of a still picture or animation of every room
         whose pools hold it.
     20. the Pyramid Entrance's (WP-171), Gen 2 only, in check 11: each
         LogicStatement's tag 4 value (0x437550: the scene of the exit
         clicked) is a scene that an exit of every room whose pools hold it
         leads to; and so is each scene in a room's exit sequences (tag 5)
         and first-time exits (tag 22).
     21. the Pyramid Interior's (WP-172), Gen 2 only, in check 11: each
         scene in a room's first-time entrances (tag 21) is one its
         entrances (tag 4) list; and each exit's scene, and each op 9's in
         the room's sets, is one the switch at 0x403D30 has a case for: 0
         to 29, 31 to 38, 50 and 51.
     22. the King's Chamber's (WP-174), Gen 2 only, in check 11: each
         LogicStatement's tag 2 value (0x437550: the avatar clicked) is an
         avatar placed in every room whose pools hold it; and the room of
         the application's 0x28 has what the King's Chamber's constructor
         (0x44E020) asks it for by number: still pictures 8 and 9, avatar
         6, and sequence 96 in its sets.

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

    And <archive>.level.csv (WP-156): Index, Name, Type and Fields, one row
    for each LevelScene, ClueList, ClueInformation, SuspectList and
    SuspectInformation that passes. A list's row gives its count and the MD5
    of its records' fields as text; a ClueList's also names its final clue.
    The engine's level-3 "level" lines give the same text.

    And <archive>.rooms.csv (WP-157): Index, Name, Type and Fields, one row
    for each object of the room types that passes, its Fields "<n> records,
    md5 <md5>", the MD5 of its records as -Name prints them, joined by
    newlines. The engine's level-3 "room" lines give the same text.

    And <archive>.clicks.csv (WP-158): the same for each CharacterWithSound
    that passes. The engine's level-3 "clicks" lines give the same text.

    And <archive>.toolbar.csv (WP-159): the same for each object of the
    toolbar's types that passes. The engine's level-3 "toolbar" lines give
    the same text.

    And <archive>.suspects.csv (WP-160): Index, Name, Type and Fields, one
    row for each SuspectsAndCluesScene that passes. The engine's level-3
    "suspects" line gives the same text.

    And <archive>.diary.csv (WP-163): Index, Name, Type and Fields, one row
    for each DiaryScene that passes. The engine's level-3 "diary" line gives
    the same text.

    And <archive>.generic.csv (WP-167): Index, Name, Type and Fields, one row
    for each GenericScene that passes. The engine's level-3 "generic scene"
    lines give the same text.

    And <archive>.chance.csv (WP-168): the same for each CommonApplicationData
    that passes, its Fields the three chances by level. Each is also printed
    as the engine's level-3 "chance" line gives it.

    -Mystery replays the mystery Jinx's 0x4013E0 draws for a level, from the
    seeds the engine logged, and prints the engine's "mystery:" line:
    the culprit, the herring positions, the five clues, the final clue and
    slots 7-18 and 20. A wrong replay names the step that differs.

    -Mouths prints the mouth an Avatar shows at each lip-sync tick over a
    line (-Line), from the sound's own lip-sync bytes and the rule in
    mmfw-sounds.md: "mouths <avatar> <archive> <member>: <ms> ms, <n>
    lip-sync bytes, <t> ticks of <tick> ms, <mouths>", one digit a tick. The
    engine's level-3 "mouths" lines give the same text.

    -Idle prints a room's idle timer ticks (0x42FF30) from a generator seeded
    with the given seed, every avatar taken as free: "idle tick <k>: fidget
    <avatar>", "<avatar> says <archive> <member>" or "sequence <id>". The
    engine's level-3 "idle tick" lines give the same text.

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

.PARAMETER Mystery
    Replay a mystery at this level (0 Spooky, 1 Spookier, 2 Spooktacular)
    and print its line. Needs one archive with a ClueList, and -Seeds.
    Writes no CSV.

.PARAMETER Seeds
    The seeds, in the order the engine took them, separated by commas or
    spaces, as its "mystery:" line logs them. Too few is a fault; any left
    over are noted.

.PARAMETER Culprit
    The culprit setting, as the engine's "culprit" key: SUSPECT_HELMUT,
    SUSPECT_STARRY, SUSPECT_ISHMAEL, SUSPECT_JOSEPH or SUSPECT_TURNBUCKLES,
    with case. Anything else, or none, draws the culprit.

.PARAMETER Mouths
    An Avatar's name: print its mouths over -Line. Needs one archive, with
    the line's sounds archive in its folder. Writes no CSV.

.PARAMETER Line
    The line, a sound field in hex as a Sequence's op 1 holds it
    (0x000001C0 is Mummy.MMA 448 in Jinx).

.EXAMPLE
    pwsh tools\Get-MmfwScript.ps1 tools\exes\jinx tools\exes\activity tools\exes\casefile1

.EXAMPLE
    pwsh tools\Get-MmfwScript.ps1 tools\exes\jinx -Name theMainMenuScene

.EXAMPLE
    pwsh tools\Get-MmfwScript.ps1 tools\exes\jinx -Mouths fredAAvatar -Line 0x000001C0

.PARAMETER Idle
    "<seed>,<ticks>": print the idle timer's ticks for the room -Name names.
    Needs one archive. Writes no CSV.

.EXAMPLE
    pwsh tools\Get-MmfwScript.ps1 tools\exes\jinx -Mystery 1 -Seeds "11,22,33,44,55" -Culprit SUSPECT_JOSEPH

.EXAMPLE
    pwsh tools\Get-MmfwScript.ps1 tools\exes\jinx -Name theGenterCommonInfo -Idle 147,10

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

    [string]$Name,

    [ValidateRange(0, 2)]
    [int]$Mystery = -1,

    [string]$Seeds,

    [string]$Culprit = '',

    [string]$Mouths,

    [string]$Line,

    [string]$Idle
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
        // The Level scene and the mystery's tables (WP-156).
        { "LevelScene", new[] { "0:pict", "4:snd", "8:snd", "12:snd", "16:snd", "20:obj:ThreeStateButton" } },
        { "ClueList", new[] { "2:obj:ClueInformation" } },
        // A clue's pictures (at rest, pressed, under the mouse), its text and
        // its voice, as the Suspects and Clues scene reads them (WP-160).
        { "ClueInformation", new[] { "8:pict", "12:pict", "16:pict", "20:obj:Picture", "24:snd" } },
        { "SuspectList", new[] { "2:obj:SuspectInformation" } },
        { "SuspectInformation", new[] { "8:snd" } },
        // The Suspects and Clues scene (WP-160).
        { "SuspectsAndCluesScene", new[] { "0:pict", "4:snd", "8:snd", "12:snd", "16:obj:ThreeStateButton", "20:obj:Sound", "24:obj:Sound" } },
        // The Diary (WP-163): 0x449E70 reads 4, 8 and 0xC as objects, not 0.
        { "DiaryScene", new[] { "4:obj:ThreeStateButton", "8:obj:AnimationInstance", "12:obj:PageSetList" } },
        { "PageSetList", new string[0] },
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
        string tag = kind == "pict" ? "Pictures" : kind == "film" ? "Films" : "Sounds";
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
        // And the Level scene's and the mystery's (WP-156).
        { "LevelScene", 24 }, { "ClueList", 10 }, { "ClueInformation", 32 }, { "SuspectList", 10 }, { "SuspectInformation", 12 },
        // And the Suspects and Clues scene's (WP-160).
        { "SuspectsAndCluesScene", 32 },
        // And the Diary's (WP-163).
        { "DiaryScene", 16 }, { "PageSetList", 10 },
        // And the rooms' other scene type (WP-167).
        { "GenericScene", 4 },
        // And the rooms' (WP-157).
        { "GameCenterScene", 4 }, { "CommonInteractionScene", 10 }, { "Sequence", 10 }, { "SequenceSet", 8 }, { "ExitSequenceSet", 8 },
        { "SceneAndGameState", 8 }, { "Avatar", 10 }, { "AvatarInstance", 14 }, { "LipsPicture", 6 }, { "Dialog", 8 },
        { "LogicStatementPool", 4 }, { "LogicStatement", 10 }, { "AnimationObject", 14 }, { "PictureObject", 22 }, { "Clickable", 12 },
        { "ExitMolecule", 22 }, { "SequenceIDs", 4 },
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

    public static readonly string[] LevelNames = { "Spooky", "Spookier", "Spooktacular" };

    // Whether a clue's level rule allows it at level L (0x4013E0): 0 any
    // level, 1 Spooky only, 2 any but Spooky.
    public static bool Allowed(int rule, int level) {
        return rule == 0 || (rule == 1 ? level == 0 : level != 0);
    }

    // One line for each LevelScene, ClueList, ClueInformation, SuspectList and
    // SuspectInformation (WP-156), after CheckRefs(), as the engine logs it at
    // resource level 3. A Level scene needs buttons with IDs 0, 1 and 2 (the
    // voices are bound to them, 0x44E330); a clue's suspect is 0-5 and its
    // level rule 0-2; a suspect's ID is 0-4. A ClueList needs a suspect for
    // each clue, one final clue (suspect 5), and, at each level, enough of
    // every suspect's clues to deal the culprit's (Spooky 4, the others 3).
    // Faulted objects get no line.
    public List<string[]> LevelRows(List<Neighbour> near) {
        List<int> suspects = new List<int>();
        foreach (ScriptObject o in Objects) {
            if (o.Fault != "" || (o.Type != "ClueInformation" && o.Type != "SuspectInformation"))
                continue;
            if (o.Records != 1) {
                o.Fault = o.Records + " records, not 1";
                continue;
            }
            if (o.Type == "SuspectInformation") {
                int id = Field(o, 0, 0);
                if (id < 0 || id > 4)
                    o.Fault = "suspect ID " + id + ", not 0-4";
                else
                    suspects.Add(id);
            } else {
                int s = Field(o, 0, 4), r = Field(o, 0, 28);
                if (s < 0 || s > 5)
                    o.Fault = "suspect " + s + ", not 0-5";
                else if (r < 0 || r > 2)
                    o.Fault = "level rule " + r + ", not 0-2";
            }
        }
        List<string[]> rows = new List<string[]>();
        foreach (ScriptObject o in Objects) {
            if (o.Fault != "")
                continue;
            string text;
            if (o.Type == "LevelScene") {
                if (o.Records != 1) {
                    o.Fault = o.Records + " records, not 1";
                    continue;
                }
                int bi = ObjectOf(Field(o, 0, 20));
                string fault = "";
                for (int id = 0; id < 3 && fault == "" && bi >= 0; id++) {
                    bool found = false;
                    for (int r = 0; r < Objects[bi].Records; r++)
                        if (Field(Objects[bi], r, 0) == id)
                            found = true;
                    if (!found)
                        fault = "its buttons have no ID " + id + ", " + LevelNames[id];
                }
                if (fault != "") {
                    o.Fault = fault;
                    continue;
                }
                text = "background " + Named(Field(o, 0, 0), "pict", near) + " music " + Named(Field(o, 0, 4), "snd", near) +
                    " voices " + Named(Field(o, 0, 8), "snd", near) + ", " + Named(Field(o, 0, 12), "snd", near) + ", " +
                    Named(Field(o, 0, 16), "snd", near) + " buttons " + Named(Field(o, 0, 20), "obj:ThreeStateButton", near);
            } else if (o.Type == "ClueInformation") {
                text = "clue " + Field(o, 0, 0) + " suspect " + Field(o, 0, 4) + " rule " + Field(o, 0, 28) + " pictures " +
                    Named(Field(o, 0, 8), "pict", near) + ", " + Named(Field(o, 0, 12), "pict", near) + ", " + Named(Field(o, 0, 16), "pict", near) +
                    " text " + Named(Field(o, 0, 20), "obj:Picture", near) + " voice " + Named(Field(o, 0, 24), "snd", near);
            } else if (o.Type == "SuspectInformation") {
                text = "suspect " + Field(o, 0, 0) + " button " + Field(o, 0, 4) + " voice " + Named(Field(o, 0, 8), "snd", near);
            } else if (o.Type == "SuspectList") {
                List<string> lines = new List<string>();
                for (int r = 0; r < o.Records; r++)
                    lines.Add(Named(Field(o, r, 2), "obj:SuspectInformation", near));
                text = o.Records + " suspects, md5 " + Md5Of(string.Join("\n", lines));
            } else if (o.Type == "ClueList") {
                List<string> lines = new List<string>();
                List<int[]> clues = new List<int[]>();
                string fault = "", final = "";
                int finals = 0;
                for (int r = 0; r < o.Records; r++) {
                    lines.Add(Named(Field(o, r, 2), "obj:ClueInformation", near));
                    int ci = ObjectOf(Field(o, r, 2));
                    if (ci < 0 || Objects[ci].Fault != "") {
                        fault = "clue " + r + " is object " + ci + ", which fails its own check";
                        break;
                    }
                    int s = Field(Objects[ci], 0, 4);
                    if (s == 5) {
                        finals++;
                        final = "object " + ci + " " + Objects[ci].Name;
                    } else if (!suspects.Contains(s)) {
                        fault = "clue " + r + "'s suspect " + s + " has no SuspectInformation";
                        break;
                    }
                    clues.Add(new[] { Field(Objects[ci], 0, 0), s, Field(Objects[ci], 0, 28) });
                }
                if (fault == "" && finals != 1)
                    fault = finals + " final clues (suspect 5), not 1";
                for (int level = 0; level < 3 && fault == ""; level++) {
                    int need = level == 0 ? 4 : 3;
                    foreach (int s in suspects) {
                        int mine = 0, others = 0;
                        foreach (int[] c in clues)
                            if (c[1] != 5 && Allowed(c[2], level)) {
                                if (c[1] == s) mine++; else others++;
                            }
                        if (mine < need) {
                            fault = "suspect " + s + " has " + mine + " clues at " + LevelNames[level] + ", fewer than " + need;
                            break;
                        }
                        if (others < 5 - need) {
                            fault = "suspect " + s + " has " + others + " other suspects' clues at " + LevelNames[level] + ", fewer than " + (5 - need);
                            break;
                        }
                    }
                }
                if (fault != "") {
                    o.Fault = fault;
                    continue;
                }
                text = o.Records + " clues, final " + final + ", md5 " + Md5Of(string.Join("\n", lines));
            } else {
                continue;
            }
            rows.Add(new string[] { o.Index.ToString(), o.Name, o.Type, text });
        }
        return rows;
    }

    // One line for each SuspectsAndCluesScene (WP-160), after LevelRows(), as
    // the engine logs it at resource level 3. 0x45D520 needs button 0 (done),
    // 6 to 11 (the clues) and each suspect's; the idle lines play in turn, so
    // neither list may be empty. Faulted objects get no line.
    public List<string[]> SuspectsRows(List<Neighbour> near) {
        List<string[]> rows = new List<string[]>();
        foreach (ScriptObject o in Objects) {
            if (o.Fault != "" || o.Type != "SuspectsAndCluesScene")
                continue;
            if (o.Records != 1) {
                o.Fault = o.Records + " records, not 1";
                continue;
            }
            int bi = ObjectOf(Field(o, 0, 16));
            HashSet<int> ids = new HashSet<int>();
            for (int r = 0; bi >= 0 && r < Objects[bi].Records; r++)
                ids.Add(Field(Objects[bi], r, 0));
            string fault = "";
            for (int id = 0; id < 12 && fault == ""; id = id == 0 ? 6 : id + 1)
                if (!ids.Contains(id))
                    fault = "its buttons have no ID " + id + (id == 0 ? ", done" : ", clue " + (id - 5) + "'s");
            foreach (ScriptObject s in Objects)
                if (fault == "" && s.Type == "SuspectInformation" && s.Fault == "" && !ids.Contains(Field(s, 0, 4)))
                    fault = "its buttons have no ID " + Field(s, 0, 4) + ", suspect " + Field(s, 0, 0) + "'s";
            for (int k = 20; k <= 24 && fault == ""; k += 4) {
                int li = ObjectOf(Field(o, 0, k));
                if (li < 0 || Objects[li].Records == 0)
                    fault = "its idle lines at " + k + " are empty";
            }
            if (fault == "" && Field(o, 0, 28) <= 0)
                fault = "its idle time is " + Field(o, 0, 28) + " ms";
            if (fault != "") {
                o.Fault = fault;
                continue;
            }
            rows.Add(new string[] { o.Index.ToString(), o.Name, o.Type, SuspectsLine(o, near) });
        }
        return rows;
    }
    public string SuspectsLine(ScriptObject o, List<Neighbour> near) {
        return "background " + Named(Field(o, 0, 0), "pict", near) + " music " + Named(Field(o, 0, 4), "snd", near) + " lines " +
            Named(Field(o, 0, 8), "snd", near) + ", " + Named(Field(o, 0, 12), "snd", near) + " buttons " +
            Named(Field(o, 0, 16), "obj:ThreeStateButton", near) + " idle " + Named(Field(o, 0, 20), "obj:Sound", near) + ", " +
            Named(Field(o, 0, 24), "obj:Sound", near) + " time " + Field(o, 0, 28);
    }

    // One line for each DiaryScene (WP-163), after SuspectsRows(), as the
    // engine logs it at resource level 3. 0x449E70 needs buttons 0 (the room's
    // picture) and 1 (the next page), and an AnimationInstance whose
    // Animation passes; 0x449C50 plays each PageSetList record's u16 at 2 as a
    // label of it, so each must be one its frames carry. Faulted objects get
    // no line.
    public List<string[]> DiaryRows(List<Neighbour> near) {
        List<string[]> rows = new List<string[]>();
        foreach (ScriptObject o in Objects) {
            if (o.Fault != "" || o.Type != "DiaryScene")
                continue;
            if (o.Records != 1) {
                o.Fault = o.Records + " records, not 1";
                continue;
            }
            string fault = "";
            int bi = ObjectOf(Field(o, 0, 4)), ai = ObjectOf(Field(o, 0, 8)), pi = ObjectOf(Field(o, 0, 12));
            if (bi < 0 || ai < 0 || pi < 0)
                fault = "its " + (bi < 0 ? "buttons are" : ai < 0 ? "animation is" : "pages are") + " none";
            List<int> ids = new List<int>();
            for (int r = 0; fault == "" && r < Objects[bi].Records; r++)
                ids.Add(Field(Objects[bi], r, 0));
            ids.Sort();
            if (fault == "" && string.Join(" ", ids) != "0 1")
                fault = "its buttons are IDs " + (ids.Count == 0 ? "none" : string.Join(" ", ids)) + ", not 0 and 1";
            ScriptObject inst = fault == "" ? Objects[ai] : null;
            int ani = -1;
            if (fault == "" && (inst.Fault != "" || inst.Records != 1))
                fault = "its animation, object " + ai + ", " + (inst.Fault != "" ? "fails its own check" : "has " + inst.Records + " records, not 1");
            if (fault == "") {
                ani = ObjectOf(Field(inst, 0, 0));
                if (ani < 0 || ani >= Objects.Length || Objects[ani].Type != "Animation" || Objects[ani].Fault != "")
                    fault = "its animation instance, object " + ai + ", names no Animation that passes";
            }
            List<int> labels = null;
            if (fault == "") {
                int sprites, channels;
                if (CheckAnimation(Objects[ani], near, out sprites, out channels, out labels) != "")
                    fault = "its animation, object " + ani + " " + Objects[ani].Name + ", fails its own check";
            }
            List<int> pages = new List<int>();
            if (fault == "" && Objects[pi].Records == 0)
                fault = "its pages, object " + pi + ", are empty";
            for (int r = 0; fault == "" && r < Objects[pi].Records; r++) {
                int label = Field16(Objects[pi], r, 2);
                if (!labels.Contains(label))
                    fault = "page " + (r + 1) + " names label " + label + ", which " + Objects[ani].Name + " hasn't";
                pages.Add(label);
            }
            if (fault != "") {
                o.Fault = fault;
                continue;
            }
            rows.Add(new string[] { o.Index.ToString(), o.Name, o.Type, "buttons " + Named(Field(o, 0, 4), "obj:ThreeStateButton", near) +
                " animation " + Named(Field(o, 0, 8), "obj:AnimationInstance", near) + ", " + Named(Field(inst, 0, 0), "obj:Animation", near) +
                " at (" + Field16(inst, 0, 4) + ", " + Field16(inst, 0, 6) + ") layer " + U16At(inst, 0, 8) + " pages " +
                Named(Field(o, 0, 12), "obj:PageSetList", near) + ", labels " + string.Join(" ", pages) });
        }
        return rows;
    }

    // One line for each GenericScene (WP-167), as the engine logs it at
    // resource level 3: "room <object>". Its constructor (0x44DF40) opens its
    // one field as the room's record and hands it to the room base
    // (0x401CB0, 0x4353C0), so it must land on a CommonInteractionScene.
    // Gen 2 only, as RoomRows(). Faulted objects get no line.
    public List<string[]> GenericRows(List<Neighbour> near) {
        List<string[]> rows = new List<string[]>();
        if (!IsGen2())
            return rows;
        foreach (ScriptObject o in Objects) {
            if (o.Fault != "" || o.Type != "GenericScene")
                continue;
            if (TypeSizes[o.TypeIndex] != 4) {
                o.Fault = "a GenericScene of " + TypeSizes[o.TypeIndex] + " bytes, not 4";
                continue;
            }
            if (o.Records != 1) {
                o.Fault = o.Records + " records, not 1";
                continue;
            }
            string room;
            try {
                room = Named(Field(o, 0, 0), "obj:CommonInteractionScene", near);
            } catch (ScriptFault e) {
                o.Fault = "its room: " + e.Message;
                continue;
            }
            if (room == "none") {
                o.Fault = "its room is none";
                continue;
            }
            rows.Add(new string[] { o.Index.ToString(), o.Name, o.Type, "room " + room });
        }
        return rows;
    }

    // One line for each CommonApplicationData (WP-168), as the engine logs it
    // at resource level 3: the clickables' chances of tag 7's sequence by
    // level. The stage's constructor (0x43C650) reads offsets 4, 8 and 12
    // into +0x4F0 to +0x4F8; 0x43CFE0 picks one by the game state's slot 3;
    // 0x43E6B0 plays tag 7's sequence when a draw of 0 to 100 is under it.
    // Gen 2 only, as RoomRows(). Faulted objects get no line.
    public List<string[]> ChanceRows() {
        List<string[]> rows = new List<string[]>();
        if (!IsGen2())
            return rows;
        string[] levels = { "Spooky", "Spookier", "Spooktacular" };
        foreach (ScriptObject o in Objects) {
            if (o.Fault != "" || o.Type != "CommonApplicationData")
                continue;
            if (TypeSizes[o.TypeIndex] < 20 || o.Records < 1) {
                o.Fault = o.Records + " records of " + TypeSizes[o.TypeIndex] + " bytes, not one of 20";
                continue;
            }
            List<string> parts = new List<string>();
            for (int k = 0; k < 3 && o.Fault == ""; k++) {
                int c = Field(o, 0, 4 + 4 * k);
                if (c < 0 || c > 100)
                    o.Fault = "the chance at level " + k + " is " + c + ", not 0 to 100";
                parts.Add(levels[k] + " " + c);
            }
            if (o.Fault == "")
                rows.Add(new string[] { o.Index.ToString(), o.Name, o.Type, string.Join(", ", parts) });
        }
        return rows;
    }

    // Replay Jinx's mystery (0x4013E0) at a level from the seeds the engine
    // logged, in the order it used them, and give the line it logs (WP-156).
    // culprit is the culprit setting's name, or "" for a draw.
    public string Mystery(int level, Queue<int> seeds, string culprit) {
        int list = -1;
        foreach (ScriptObject o in Objects)
            if (o.Type == "ClueList" && o.Fault == "") { list = o.Index; break; }
        if (list < 0)
            throw new ScriptFault("no ClueList that passes");
        List<int> used = new List<int>();
        Func<int> seed = () => {
            if (seeds.Count == 0)
                throw new ScriptFault("the mystery needs more seeds than the " + used.Count + " given");
            used.Add(seeds.Peek());
            return seeds.Dequeue();
        };
        int a = 5, b = 5;
        if (level == 0) { a = 3; b = 4; } else if (level == 1) { a = 4; }
        Deck d15 = new Deck(4, seed);
        int s15 = d15.Draw();
        if (s15 == a || s15 == b) {
            s15 = d15.Draw();
            if (s15 == a || s15 == b)
                s15 = d15.Draw();
        }
        Generator g = new Generator(seed());
        int c = Array.IndexOf(CulpritNames, culprit);
        string how = "set";
        if (c < 0) { c = g.Draw(0, 4); how = "drawn"; }
        List<int> mine = new List<int>(), others = new List<int>();
        int final = -1;
        ScriptObject cl = Objects[list];
        for (int r = 0; r < cl.Records; r++) {
            int ci = ObjectOf(Field(cl, r, 2));
            int s = Field(Objects[ci], 0, 4), rule = Field(Objects[ci], 0, 28), id = Field(Objects[ci], 0, 0);
            if (s == c) { if (Allowed(rule, level)) mine.Add(id); }
            else if (s != 5) { if (Allowed(rule, level)) others.Add(id); }
            else final = id;
        }
        Deck dMine = new Deck(mine.Count, seed), dOthers = new Deck(others.Count, seed), dHerring = new Deck(5, seed);
        int h1 = -1, h2 = -1;
        if (level == 0) h1 = dHerring.Draw();
        else if (level == 1 || level == 2) { h1 = dHerring.Draw(); h2 = dHerring.Draw(); }
        int[] clues = new int[5];
        for (int k = 0; k < 5; k++)
            clues[k] = k == h1 || k == h2 ? others[dOthers.Draw()] : mine[dMine.Draw()];
        int t = level == 0 ? 2 : level == 1 ? 3 : 4;
        int[] slots = { c, 5, clues[0], clues[1], clues[2], clues[3], clues[4], 8, s15, a, b, t };
        List<int> herrings = new List<int>();
        foreach (int h in new[] { h1, h2 })
            if (h >= 0) herrings.Add(h);
        herrings.Sort();
        return "mystery: level " + level + " " + LevelNames[level] + ", culprit " + c + " " + SuspectNames[c] + " (" + how + "), herrings at " +
            string.Join(" ", herrings) + ", clues " + string.Join(" ", clues) + ", final " + final + "; slots 7-18 " + string.Join(" ", slots) +
            ", 20 " + t + "; seeds " + string.Join(" ", used);
    }

    public static readonly string[] CulpritNames = { "SUSPECT_HELMUT", "SUSPECT_STARRY", "SUSPECT_ISHMAEL", "SUSPECT_JOSEPH", "SUSPECT_TURNBUCKLES" };
    public static readonly string[] SuspectNames = { "Helmut", "Starry", "Ishmael", "Joseph", "Turnbuckles" };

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

    // The rooms' types (WP-157), as Jinx reads them: the room record
    // (CommonInteractionScene, 0x4353C0, its tags by the switch at 0x436CE0),
    // the sequence player (0x440490), the avatars (0x42E980) and the logic
    // (0x437550). Gen 2 only, an archive whose application is Jinx's or
    // Activity Challenge's (MummyApplication, BonusApplication): Case File #1
    // (Gen 3, SMApplication) lays these
    // types out its own way, so its objects of them are listed, not checked.
    public static readonly string[] RoomTypes = { "GameCenterScene", "CommonInteractionScene", "Sequence", "SequenceSet",
        "ExitSequenceSet", "SceneAndGameState", "Avatar", "AvatarInstance", "LipsPicture", "Dialog", "LogicStatementPool",
        "LogicStatement", "AnimationObject", "PictureObject", "Clickable", "ExitMolecule", "SequenceIDs" };

    public static readonly string[] Gen2Applications = { "MummyApplication", "BonusApplication" };
    public bool IsGen2() {
        foreach (string t in TypeNames)
            if (Array.IndexOf(Gen2Applications, t) >= 0)
                return true;
        return false;
    }

    // What each tag's value is: "pict", "snd", "film", "obj:<Type>" or "num".
    public static readonly Dictionary<int, string> RoomTags = new Dictionary<int, string> {
        { 0, "pict" }, { 1, "snd" }, { 2, "obj:ExitMolecule" }, { 3, "obj:AvatarInstance" }, { 4, "obj:ExitSequenceSet" },
        { 5, "obj:ExitSequenceSet" }, { 6, "num" }, { 7, "num" }, { 8, "obj:Clickable" }, { 9, "obj:ToolbarScene" },
        { 10, "obj:PictureObject" }, { 11, "obj:AnimationObject" }, { 12, "obj:CharacterWithSound" }, { 14, "obj:CharacterWithSound" },
        { 15, "obj:SequenceIDs" }, { 16, "obj:CharacterWithSound" }, { 17, "obj:SequenceIDs" }, { 19, "obj:LogicStatementPool" },
        { 20, "obj:LogicStatementPool" }, { 21, "obj:SceneAndGameState" }, { 22, "obj:SceneAndGameState" }, { 23, "obj:SequenceSet" },
    };
    public static readonly Dictionary<int, string> AvatarTags = new Dictionary<int, string> {
        { 0, "num" }, { 1, "obj:Animation" }, { 2, "num" }, { 3, "num" }, { 4, "num" }, { 5, "num" }, { 6, "obj:LipsPicture" }, { 7, "snd" },
    };
    // The player's cases (0x440490): ops 1, 3, 30 and 32 are the values of
    // the op before them; every other op it has is here.
    public static readonly Dictionary<int, string> SequenceOps = new Dictionary<int, string> {
        { 0, "num" }, { 1, "snd" }, { 2, "num" }, { 3, "num" }, { 4, "film" }, { 5, "obj:Animation" }, { 6, "num" }, { 7, "num" },
        { 8, "num" }, { 9, "num" }, { 10, "num" }, { 11, "num" }, { 12, "num" }, { 13, "num" }, { 14, "num" }, { 15, "num" },
        { 16, "num" }, { 17, "num" }, { 18, "num" }, { 19, "num" }, { 21, "num" }, { 23, "num" }, { 24, "num" }, { 25, "num" },
        { 26, "num" }, { 27, "num" }, { 28, "obj:PictureObject" }, { 29, "num" }, { 30, "num" }, { 31, "num" }, { 32, "num" },
        { 33, "num" }, { 34, "num" },
    };
    // The op each value op follows: 1 after 0, 3 after 2 or 6, 30 after 29, 32 after 31.
    static readonly Dictionary<int, int[]> ValueOps = new Dictionary<int, int[]> {
        { 1, new[] { 0 } }, { 3, new[] { 2, 6 } }, { 30, new[] { 29 } }, { 32, new[] { 31 } },
    };

    int Tag(ScriptObject o, int r) { return Field16(o, r, 0) & 0xFFFF; }
    int U16At(ScriptObject o, int r, int off) { return Field16(o, r, off) & 0xFFFF; }

    string Value(int v, string kind, List<Neighbour> near) {
        return kind == "num" ? v.ToString() : Named(v, kind, near);
    }

    // Record r of a room type as text; a reference that doesn't land throws.
    public string RoomLine(ScriptObject o, int r, List<Neighbour> near) {
        switch (o.Type) {
        case "GameCenterScene":
            return "room " + Named(Field(o, r, 0), "obj:CommonInteractionScene", near);
        case "CommonInteractionScene":
        case "Sequence":
        case "Avatar":
        case "LogicStatement": {
            int tag = Tag(o, r);
            Dictionary<int, string> kinds = o.Type == "CommonInteractionScene" ? RoomTags : o.Type == "Sequence" ? SequenceOps :
                o.Type == "Avatar" ? AvatarTags : null;
            string kind = "num";
            if (kinds != null && !kinds.TryGetValue(tag, out kind))
                throw new ScriptFault((o.Type == "Sequence" ? "op " : "tag ") + tag + ", which Jinx's reader doesn't have");
            if (o.Type == "LogicStatement" && tag > 14)
                throw new ScriptFault("tag " + tag + ", which Jinx's reader doesn't have");
            return tag + " " + Value(Field(o, r, 2), kind, near);
        }
        case "SequenceSet":
            return Field(o, r, 0) + " " + Named(Field(o, r, 4), "obj:Sequence", near);
        case "ExitSequenceSet":
            return "scene " + Field(o, r, 0) + " sequence " + Field(o, r, 4);
        case "SceneAndGameState":
            if (Field(o, r, 4) < 0 || Field(o, r, 4) >= 91)
                throw new ScriptFault("flag " + Field(o, r, 4) + ", past the game state's 91");
            return "scene " + Field(o, r, 0) + " flag " + Field(o, r, 4);
        case "AvatarInstance":
            return Named(Field(o, r, 0), "obj:Avatar", near) + " at (" + Field16(o, r, 4) + ", " + Field16(o, r, 6) + ") layer " +
                U16At(o, r, 8) + " dialog " + Named(Field(o, r, 10), "obj:Dialog", near);
        case "LipsPicture": {
            byte[] m = Member(o);
            return Named(Field(o, r, 0), "pict", near) + " " + m[r * 6 + 4] + " " + m[r * 6 + 5];
        }
        case "Dialog":
            return Field(o, r, 0) + " " + Field(o, r, 4);
        case "LogicStatementPool":
            return Named(Field(o, r, 0), "obj:LogicStatement", near);
        case "AnimationObject":
            return "id " + Field(o, r, 0) + " layer " + U16At(o, r, 4) + " " + Named(Field(o, r, 6), "obj:Animation", near) +
                " cursor " + Field(o, r, 10);
        case "PictureObject":
            return "id " + Field(o, r, 0) + " " + Named(Field(o, r, 4), "pict", near) + " layer " + U16At(o, r, 8) + " at (" +
                Field16(o, r, 10) + ", " + Field16(o, r, 12) + ") " + Named(Field(o, r, 14), "snd", near) + " cursor " + Field(o, r, 18);
        case "Clickable":
            return "id " + Field(o, r, 0) + " layer " + U16At(o, r, 4) + " " + U16At(o, r, 6) + " " +
                Named(Field(o, r, 8), "obj:Animation", near);
        case "ExitMolecule":
            return "scene " + Field(o, r, 0) + " (" + Field16(o, r, 4) + ", " + Field16(o, r, 6) + ")-(" + Field16(o, r, 8) + ", " +
                Field16(o, r, 10) + ") layer " + U16At(o, r, 12) + " " + Named(Field(o, r, 14), "snd", near) + " cursor " + Field(o, r, 18);
        case "SequenceIDs":
            return Field(o, r, 0).ToString();
        }
        throw new ScriptFault("not a room type");
    }

    // What is wrong with a room object's records as a whole, or "".
    string RoomFault(ScriptObject o, List<Neighbour> near) {
        if (o.Records == 0)
            return "no records";
        if (o.Type == "Sequence") {
            for (int r = 0; r < o.Records; r++) {
                int op = Tag(o, r), v = Field(o, r, 2);
                string at = "step " + r + ": ";
                int[] after;
                if (ValueOps.TryGetValue(op, out after) && (r == 0 || Array.IndexOf(after, Tag(o, r - 1)) < 0))
                    return at + "op " + op + " isn't after op " + string.Join(" or ", after);
                foreach (KeyValuePair<int, int[]> p in ValueOps)
                    if (Array.IndexOf(p.Value, op) >= 0 && (r + 1 >= o.Records || Tag(o, r + 1) != p.Key))
                        return at + "op " + op + " isn't followed by op " + p.Key;
                if (op == 29 && (v < 0 || v >= 26))
                    return at + "slot " + v + ", past the game state's 26";
                if (op == 31 && (v < 0 || v >= 91))
                    return at + "flag " + v + ", past the game state's 91";
                if (op == 32 && v != 0 && v != 1)
                    return at + "flag value " + v + ", not 0 or 1";
                if (op == 34 && v <= 0)
                    return at + "a wait of " + v + " ms";
            }
        } else if (o.Type == "Avatar") {
            int[] seen = new int[8];
            for (int r = 0; r < o.Records; r++)
                seen[Tag(o, r)]++;
            for (int t = 0; t < 6; t++)
                if (seen[t] != 1)
                    return "tag " + t + " " + seen[t] + " times, not once";
            if (seen[6] == 0)
                return "no mouths (tag 6)";
            if (seen[7] > 1)
                return "tag 7 " + seen[7] + " times";
            int ai = ObjectOf(AvatarValue(o, 1)), sprites, channels;
            List<int> labels;
            if (ai < 0 || CheckAnimation(Objects[ai], near, out sprites, out channels, out labels) != "")
                return "its animation " + ai + " fails its own check";
            // Its rest label; the talking label, 6 (0x440575), is gone to only
            // when it speaks, and Activity Challenge's skier has none.
            if (!labels.Contains(AvatarValue(o, 2)))
                return "its animation has no label " + AvatarValue(o, 2) + " (tag 2, at rest)";
            if (AvatarValue(o, 3) < 0 || AvatarValue(o, 3) >= sprites)
                return "its mouth sprite " + AvatarValue(o, 3) + ", but the animation has " + sprites;
        } else if (o.Type == "Dialog") {
            // 0x42E980 keeps each sound but -1 for the avatar's lines (WP-158).
            for (int r = 0; r < o.Records; r++)
                if (Field(o, r, 4) != -1) {
                    try { Resolve(Field(o, r, 4), "snd", near); }
                    catch (ScriptFault e) { return "record " + r + ": " + e.Message; }
                }
        } else if (o.Type == "LogicStatement") {
            int results = 0;
            for (int r = 0; r < o.Records; r++) {
                int tag = Tag(o, r);
                string at = "record " + r + ": ";
                if (tag == 8) {
                    int op = Field(o, r, 2);
                    if (op < 0 || op > 5)
                        return at + "comparison " + op + ", not 0-5 (0x437A08)";
                    for (int k = 1; k <= 2; k++)
                        if (r + k >= o.Records || Tag(o, r + k) < 9 || Tag(o, r + k) > 13)
                            return at + "a comparison not followed by two operands (tags 9-13)";
                    r += 2;
                } else if (tag >= 9 && tag <= 13) {
                    return at + "an operand (tag " + tag + ") with no comparison before it";
                } else if (tag == 14) {
                    results++;
                    if (r != o.Records - 1)
                        return at + "its sequence (tag 14) isn't the last record";
                }
            }
            if (results != 1)
                return results + " sequences (tag 14), not 1";
        }
        return "";
    }

    public int AvatarValue(ScriptObject o, int tag) {
        for (int r = 0; r < o.Records; r++)
            if (Tag(o, r) == tag)
                return Field(o, r, 2);
        return 0;
    }

    // An avatar's mouth at each lip-sync tick over a line (LipsThread's
    // 0x441C70): the tick every tag 4 ms from 0 while the sound plays; the
    // level, the sound's lip-sync byte at place / 40 as a signed char, or 0
    // past its end (0x4116D0); the first mouth (tag 6, in order) whose
    // threshold is above the level, compared unsigned, else the last; held
    // within one of the tick before, from mouth 0. Returns the mouths as
    // digits. The engine's "mouths" line gives the same.
    public string Mouths(ScriptObject avatar, byte[] lip, long lengthMs, out int tick) {
        tick = AvatarValue(avatar, 4);
        if (tick <= 0)
            throw new ScriptFault("its lip-sync tick (tag 4) is " + tick + " ms");
        List<uint> thresholds = new List<uint>();
        for (int r = 0; r < avatar.Records; r++)
            if (Tag(avatar, r) == 6) {
                int li = ObjectOf(Field(avatar, r, 2));
                if (li < 0 || Objects[li].Type != "LipsPicture")
                    throw new ScriptFault("record " + r + " isn't a LipsPicture");
                byte[] m = Member(Objects[li]);
                thresholds.Add(m[4]);
            }
        if (thresholds.Count == 0)
            throw new ScriptFault("no mouths (tag 6)");
        StringBuilder sb = new StringBuilder();
        int prev = 0;
        for (long t = 0; t < lengthMs; t += tick) {
            long at = t / 40;
            uint level = at < lip.Length ? (uint)(int)(sbyte)lip[at] : 0;
            int mouth = thresholds.Count - 1;
            for (int k = 0; k < thresholds.Count; k++)
                if (level < thresholds[k]) {
                    mouth = k;
                    break;
                }
            mouth = Math.Max(prev - 1, Math.Min(prev + 1, mouth));
            prev = mouth;
            sb.Append("0123456789abcdefghijklmnopqrstuvwxyz"[Math.Min(mouth, 35)]);
        }
        return sb.ToString();
    }

    // The objects a room's records name with a tag, that pass.
    List<ScriptObject> TagObjects(ScriptObject room, int tag) {
        List<ScriptObject> list = new List<ScriptObject>();
        for (int r = 0; r < room.Records; r++)
            if (Tag(room, r) == tag) {
                int i = ObjectOf(Field(room, r, 2));
                if (i >= 0)
                    list.Add(Objects[i]);
            }
        return list;
    }

    // The scenes the application's switch (0x402861, table 0x403D30) has a
    // case for (WP-172); any other goes to its default, 0x403CD0.
    static bool HasSceneCase(int scene) {
        return (scene >= 0 && scene <= 29) || (scene >= 31 && scene <= 38) || scene == 50 || scene == 51;
    }

    // A room's checks across its objects: every sequence ID it names is in
    // its sequence sets, and every sequence there names only avatars it places.
    string RoomCheck(ScriptObject room) {
        Dictionary<int, int> sets = new Dictionary<int, int>();
        foreach (ScriptObject s in TagObjects(room, 23)) {
            if (s.Fault != "")
                return "its sequence set " + s.Index + " fails its own check";
            for (int r = 0; r < s.Records; r++)
                sets[Field(s, r, 0)] = ObjectOf(Field(s, r, 4));
        }
        HashSet<int> placed = new HashSet<int>();
        Dictionary<int, ScriptObject> avatarAnims = new Dictionary<int, ScriptObject>(); // each one's animation (WP-169)
        foreach (ScriptObject list in TagObjects(room, 3)) {
            if (list.Fault != "")
                return "its avatars " + list.Index + " fail their own check";
            for (int r = 0; r < list.Records; r++) {
                ScriptObject a = Objects[ObjectOf(Field(list, r, 0))];
                if (a.Fault != "")
                    return "its avatar " + a.Index + " fails its own check";
                placed.Add(AvatarValue(a, 0));
                int an = ObjectOf(AvatarValue(a, 1));
                if (an >= 0)
                    avatarAnims[AvatarValue(a, 0)] = Objects[an];
            }
        }
        // The IDs ops 13 and 14 may name: its still pictures and animations.
        HashSet<int> shown = new HashSet<int>();
        foreach (int tag in new[] { 10, 11 })
            foreach (ScriptObject p in TagObjects(room, tag)) {
                if (p.Fault != "")
                    return "tag " + tag + "'s " + p.Index + " fails its own check";
                for (int r = 0; r < p.Records; r++)
                    shown.Add(Field(p, r, 0));
            }
        // The IDs op 6 may name (0x437D20; WP-168): its animations alone.
        HashSet<int> anims = new HashSet<int>();
        foreach (ScriptObject p in TagObjects(room, 11))
            for (int r = 0; r < p.Records; r++)
                anims.Add(Field(p, r, 0));
        // Its clickables' click labels (tag 8; WP-170): a click plays label
        // n + 2, n under the count (0x43E6B0, 0x431CF0), which a frame of the
        // animation has, or the animation ends.
        foreach (ScriptObject c in TagObjects(room, 8)) {
            if (c.Fault != "")
                return "tag 8's " + c.Index + " fails its own check";
            for (int r = 0; r < c.Records; r++) {
                ScriptObject anim = Objects[ObjectOf(Field(c, r, 8))];
                HashSet<int> labels = FrameLabels(anim);
                int count = Field16(c, r, 6) & 0xFFFF;
                for (int n = 2; n < count + 2; n++)
                    if (!labels.Contains(n) && !SeqFaults.ContainsKey(c.Index))
                        SeqFaults[c.Index] = "record " + r + ": clickable " + Field(c, r, 0) + " has " + count + " click labels, 2 to " + (count + 1) +
                            ", and its " + anim.Name + " has no label " + n + ", in room " + room.Index + " " + room.Name;
            }
        }
        // Its lines' avatars (tags 12, 14, 16; WP-158).
        foreach (int tag in new[] { 12, 14, 16 })
            foreach (ScriptObject s in TagObjects(room, tag)) {
                if (s.Fault != "")
                    return "tag " + tag + "'s " + s.Index + " fails its own check";
                for (int r = 0; r < s.Records; r++)
                    if (!placed.Contains(Field(s, r, 0)))
                        SeqFaults[s.Index] = "record " + r + ": avatar " + Field(s, r, 0) + ", which room " + room.Index + " " + room.Name +
                            " doesn't place";
            }
        Func<int, string, string> want = (id, what) => sets.ContainsKey(id) ? "" : what + " names sequence " + id + ", which its sets don't have";
        string f = "";
        for (int r = 0; r < room.Records && f == ""; r++)
            if (Tag(room, r) == 6)
                f = want(Field(room, r, 2), "tag 6");
            // Tag 7 (+0xC8; WP-168): the sequence a clickable's click plays by
            // the stage's chance (0x43E6B0), unless -1.
            else if (Tag(room, r) == 7 && Field(room, r, 2) != -1)
                f = want(Field(room, r, 2), "tag 7");
        foreach (int tag in new[] { 4, 5, 15, 17 })
            foreach (ScriptObject s in TagObjects(room, tag)) {
                if (s.Fault != "")
                    return "tag " + tag + "'s " + s.Index + " fails its own check";
                for (int r = 0; r < s.Records && f == ""; r++)
                    f = want(Field(s, r, s.Type == "ExitSequenceSet" ? 4 : 0), "tag " + tag + "'s " + s.Name);
            }
        // An exit's scene with no sequences in the exit set leaves at once
        // (0x43E3F0, when 0x437AC0 gives -1): noted, not failed (WP-158).
        HashSet<int> leaving = new HashSet<int>();
        foreach (ScriptObject s in TagObjects(room, 5))
            for (int r = 0; r < s.Records; r++)
                leaving.Add(Field(s, r, 0));
        foreach (ScriptObject e in TagObjects(room, 2)) {
            if (e.Fault != "")
                return "its exits " + e.Index + " fail their own check";
            for (int r = 0; r < e.Records; r++)
                if (!leaving.Contains(Field(e, r, 0)))
                    RoomNotes.Add(room.Index + " " + room.Name + ": its exit to scene " + Field(e, r, 0) +
                        " has no sequences in its exit set (tag 5), so it leaves at once");
        }
        // The scenes its exits lead to (tag 2; WP-171). An exit sequence or a
        // first-time flag for any other is never read (0x437AC0, 0x437AF0).
        HashSet<int> exits = new HashSet<int>();
        foreach (ScriptObject e in TagObjects(room, 2))
            for (int r = 0; r < e.Records; r++)
                exits.Add(Field(e, r, 0));
        foreach (int tag in new[] { 5, 22 })
            foreach (ScriptObject s in TagObjects(room, tag)) {
                if (s.Fault != "")
                    return "tag " + tag + "'s " + s.Index + " fails its own check";
                for (int r = 0; r < s.Records; r++)
                    if (!exits.Contains(Field(s, r, 0)) && !SeqFaults.ContainsKey(s.Index))
                        SeqFaults[s.Index] = "record " + r + ": scene " + Field(s, r, 0) + ", which no exit of room " + room.Index + " " + room.Name +
                            " leads to";
            }
        // The first-time entrances (tag 21; WP-172): scenes the entrances
        // (tag 4) list. One for any other scene is never looked up (0x437AF0),
        // and the arrival meant to come first plays at random with the rest.
        HashSet<int> arrivals = new HashSet<int>();
        foreach (ScriptObject s in TagObjects(room, 4))
            for (int r = 0; r < s.Records; r++)
                arrivals.Add(Field(s, r, 0));
        foreach (ScriptObject s in TagObjects(room, 21)) {
            if (s.Fault != "")
                return "tag 21's " + s.Index + " fails its own check";
            for (int r = 0; r < s.Records; r++)
                if (!arrivals.Contains(Field(s, r, 0)) && !SeqFaults.ContainsKey(s.Index))
                    SeqFaults[s.Index] = "record " + r + ": scene " + Field(s, r, 0) + ", which no entrance of room " + room.Index + " " + room.Name +
                        " is from";
        }
        // Each exit's scene has a case (WP-172), or the game goes nowhere.
        foreach (ScriptObject e in TagObjects(room, 2))
            for (int r = 0; r < e.Records; r++)
                if (!HasSceneCase(Field(e, r, 0)) && !SeqFaults.ContainsKey(e.Index))
                    SeqFaults[e.Index] = "record " + r + ": scene " + Field(e, r, 0) + ", which the scene switch has no case for";
        foreach (int tag in new[] { 19, 20 })
            foreach (ScriptObject pool in TagObjects(room, tag)) {
                if (pool.Fault != "")
                    return "tag " + tag + "'s " + pool.Index + " fails its own check";
                for (int r = 0; r < pool.Records && f == ""; r++) {
                    ScriptObject st = Objects[ObjectOf(Field(pool, r, 0))];
                    if (st.Fault != "")
                        return "statement " + st.Index + " fails its own check";
                    // Tag 2 (WP-174): the avatar clicked, which the room
                    // places, or the statement never holds.
                    for (int k = 0; k < st.Records; k++)
                        if (Tag(st, k) == 2 && !placed.Contains(Field(st, k, 2)) && !SeqFaults.ContainsKey(st.Index))
                            SeqFaults[st.Index] = "record " + k + ": tag 2 waits for a click on avatar " + Field(st, k, 2) + ", which room " + room.Index +
                                " " + room.Name + " doesn't place";
                    // Tag 3 (WP-170): the picture or animation clicked, which
                    // the room places, or the statement never holds.
                    for (int k = 0; k < st.Records; k++)
                        if (Tag(st, k) == 3 && !shown.Contains(Field(st, k, 2)) && !SeqFaults.ContainsKey(st.Index))
                            SeqFaults[st.Index] = "record " + k + ": tag 3 waits for a click on ID " + Field(st, k, 2) + ", which room " + room.Index + " " +
                                room.Name + " has as neither a still picture nor an animation";
                    // Tag 4 (WP-171): the scene of the exit clicked.
                    for (int k = 0; k < st.Records; k++)
                        if (Tag(st, k) == 4 && !exits.Contains(Field(st, k, 2)) && !SeqFaults.ContainsKey(st.Index))
                            SeqFaults[st.Index] = "record " + k + ": tag 4 waits for a click on the exit to scene " + Field(st, k, 2) + ", which room " +
                                room.Index + " " + room.Name + " doesn't have";
                    // A statement whose sequence the room's sets lack is noted:
                    // Jinx's pizzeria without Turnbuckles names one (107).
                    int id = Field(st, (int)st.Records - 1, 2);
                    if (!sets.ContainsKey(id))
                        RoomNotes.Add(room.Index + " " + room.Name + ": statement " + st.Name + " names sequence " + id + ", which its sets don't have");
                }
            }
        if (f != "")
            return f;
        // Each sequence's speakers and players (ops 0 and 2, found by 0x437A20).
        foreach (int si in sets.Values) {
            ScriptObject s = Objects[si];
            if (s.Fault != "")
                continue;
            for (int r = 0; r < s.Records; r++) {
                if ((Tag(s, r) == 0 || Tag(s, r) == 2) && !placed.Contains(Field(s, r, 2)) && SeqFaults != null)
                    SeqFaults[si] = "step " + r + ": op " + Tag(s, r) + " names avatar " + Field(s, r, 2) + ", which room " +
                        room.Index + " " + room.Name + " doesn't place";
                // Op 2's label (WP-169), the next step's op 3: a frame of the
                // avatar's animation has it, or the search (0x406C00) runs
                // past the last step and the animation ends.
                ScriptObject avatarAnim;
                if (Tag(s, r) == 2 && r + 1 < s.Records && Tag(s, r + 1) == 3 && avatarAnims.TryGetValue(Field(s, r, 2), out avatarAnim) &&
                    !FrameLabels(avatarAnim).Contains(Field(s, r + 1, 2)) && SeqFaults != null && !SeqFaults.ContainsKey(si))
                    SeqFaults[si] = "step " + r + ": op 2 sends avatar " + Field(s, r, 2) + " to label " + Field(s, r + 1, 2) + ", which its " +
                        avatarAnim.Name + " doesn't have, in room " + room.Index + " " + room.Name;
                // Ops 13 and 14 (0x437F30; WP-158): each ID, by the rooms
                // whose sets hold the sequence.
                if (Tag(s, r) == 13 || Tag(s, r) == 14) {
                    string key = si + " " + r;
                    if (!HideRooms.ContainsKey(key))
                        HideRooms[key] = new List<string[]>();
                    HideRooms[key].Add(new[] { shown.Contains(Field(s, r, 2)) ? "1" : "0", room.Index + " " + room.Name });
                }
                // Ops 17 and 18 (0x438320, 0x438420; WP-167): the ID added to
                // or taken from the room's idle list (+0x124), which the idle
                // tick (0x42FF30) plays through 0x434DC0, so a sequence of
                // every room whose sets hold this one.
                if ((Tag(s, r) == 17 || Tag(s, r) == 18) && !sets.ContainsKey(Field(s, r, 2)) && SeqFaults != null &&
                    !SeqFaults.ContainsKey(si))
                    SeqFaults[si] = "step " + r + ": op " + Tag(s, r) + " names sequence " + Field(s, r, 2) + ", which room " + room.Index +
                        " " + room.Name + "'s sets don't have";
                // Op 9 (WP-172): the next scene, one the switch has a case for.
                if (Tag(s, r) == 9 && !HasSceneCase(Field(s, r, 2)) && SeqFaults != null && !SeqFaults.ContainsKey(si))
                    SeqFaults[si] = "step " + r + ": op 9 goes to scene " + Field(s, r, 2) + ", which the scene switch has no case for";
                // Op 6 (0x440740; WP-168): an animation object (0x437D20) of
                // every room whose sets hold the sequence. For one the room
                // hasn't, 0x437D20 returns 0 and the game calls through it.
                if (Tag(s, r) == 6 && !anims.Contains(Field(s, r, 2)) && SeqFaults != null && !SeqFaults.ContainsKey(si))
                    SeqFaults[si] = "step " + r + ": op 6 names animation object " + Field(s, r, 2) + ", which room " + room.Index + " " +
                        room.Name + " doesn't place";
            }
        }
        // The King's Chamber without Daphne (WP-174): what its constructor
        // (0x44E020) asks for by number. It hides picture 8 or 9 through
        // whatever 0x437CD0 returns, 0 for one the room lacks.
        if (room.Index == KingsChamberRoom()) {
            HashSet<int> stills = new HashSet<int>();
            foreach (ScriptObject p in TagObjects(room, 10))
                for (int r = 0; r < p.Records; r++)
                    stills.Add(Field(p, r, 0));
            string asks = ", which the King's Chamber's constructor (0x44E020) asks room " + room.Index + " " + room.Name + " for";
            foreach (int id in new[] { 8, 9 })
                if (!stills.Contains(id))
                    f = LackFault(room, 10, "no still picture " + id + asks, f);
            if (!placed.Contains(6))
                f = LackFault(room, 3, "no avatar 6" + asks, f);
            if (!sets.ContainsKey(96))
                f = LackFault(room, 23, "no sequence 96" + asks, f);
        }
        return f;
    }
    // A fault of the first object under the room's tag, which should have had
    // what is missing; of the room itself, returned, if it has no such object.
    string LackFault(ScriptObject room, int tag, string fault, string sofar) {
        List<ScriptObject> lists = TagObjects(room, tag);
        if (lists.Count == 0)
            return sofar != "" ? sofar : fault;
        if (!SeqFaults.ContainsKey(lists[0].Index))
            SeqFaults[lists[0].Index] = fault;
        return sofar;
    }
    // The room of the application's 0x28, scene 20 with flag 78 set
    // (0x402C88), or -1.
    int KingsChamberRoom() {
        if (Objects.Length == 0 || Objects[0].Type != "MummyApplication")
            return -1;
        int scene = ObjectOf(Field(Objects[0], 0, 0x28));
        return scene < 0 || Objects[scene].Type != "GenericScene" ? -1 : ObjectOf(Field(Objects[scene], 0, 0));
    }
    // The labels an Animation's frames (op 5) carry (WP-169).
    HashSet<int> FrameLabels(ScriptObject anim) {
        HashSet<int> labels;
        if (!LabelsOf.TryGetValue(anim.Index, out labels)) {
            labels = new HashSet<int>();
            for (int k = 0; k < anim.Records; k++)
                if ((Field16(anim, k, 0) & 0xFFFF) == 5 && Field16(anim, k, 2) != 0)
                    labels.Add(Field16(anim, k, 2));
            LabelsOf[anim.Index] = labels;
        }
        return labels;
    }
    Dictionary<int, HashSet<int>> LabelsOf = new Dictionary<int, HashSet<int>>();

    // An item a sequence gives or takes, or a statement asks for, that no
    // InventoryData has (WP-169): the game adds it with no check, then reads
    // its picture past the toolbar's list (0x443E50). "" if there is none.
    string ItemFault(ScriptObject o, HashSet<int> items) {
        for (int r = 0; r < o.Records; r++) {
            int tag = Tag(o, r), v = Field(o, r, 2);
            bool item = o.Type == "Sequence" ? tag == 7 || tag == 8 : tag == 1 || tag == 6 || tag == 7;
            if (item && !items.Contains(v))
                return (o.Type == "Sequence" ? "step " + r + ": op " : "record " + r + ": tag ") + tag + " names item " + v +
                    ", which no InventoryData has";
        }
        return "";
    }

    Dictionary<int, string> SeqFaults;
    // For each op 13 or 14 ("<sequence> <step>"), each room that may play it
    // and whether it has the ID ("1" or "0").
    Dictionary<string, List<string[]>> HideRooms;
    public List<string> RoomNotes = new List<string>();

    // One line for each object of the room types (WP-157), after CheckRefs(),
    // as the engine logs it at resource level 3: "<Index> <Name> <Type> <n>
    // records, md5 <md5>", the MD5 of its records as RoomLine() gives them,
    // joined by "\n". Faulted objects get no line.
    public List<string[]> RoomRows(List<Neighbour> near) {
        List<string[]> rows = new List<string[]>();
        if (!IsGen2())
            return rows;
        Dictionary<int, string> md5 = new Dictionary<int, string>();
        // Each object on its own, the avatars' and statements' parts first.
        foreach (ScriptObject o in Objects) {
            if (o.Fault != "" || Array.IndexOf(RoomTypes, o.Type) < 0)
                continue;
            int size;
            if (Sizes.TryGetValue(o.Type, out size) && TypeSizes[o.TypeIndex] != size) {
                o.Fault = "a " + o.Type + " of " + TypeSizes[o.TypeIndex] + " bytes, not " + size;
                continue;
            }
            List<string> lines = new List<string>();
            try {
                for (int r = 0; r < o.Records; r++) {
                    try { lines.Add(RoomLine(o, r, near)); }
                    catch (ScriptFault e) { throw new ScriptFault("record " + r + ": " + e.Message); }
                }
            } catch (ScriptFault e) {
                o.Fault = e.Message;
                continue;
            }
            md5[o.Index] = Md5Of(string.Join("\n", lines));
        }
        foreach (ScriptObject o in Objects)
            if (o.Fault == "" && md5.ContainsKey(o.Index) && o.Type != "CommonInteractionScene") {
                string f = RoomFault(o, near);
                if (f != "")
                    o.Fault = f;
            }
        // CharacterWithSound (WP-158): an avatar's ID and a sound.
        Dictionary<int, string> clickMd5 = new Dictionary<int, string>();
        foreach (ScriptObject o in Objects) {
            if (o.Fault != "" || o.Type != "CharacterWithSound")
                continue;
            if (TypeSizes[o.TypeIndex] != 8) {
                o.Fault = "a CharacterWithSound of " + TypeSizes[o.TypeIndex] + " bytes, not 8";
                continue;
            }
            if (o.Records == 0) {
                o.Fault = "no records";
                continue;
            }
            List<string> lines = new List<string>();
            try {
                for (int r = 0; r < o.Records; r++) {
                    try { lines.Add(ClickLine(o, r, near)); }
                    catch (ScriptFault e) { throw new ScriptFault("record " + r + ": " + e.Message); }
                }
            } catch (ScriptFault e) {
                o.Fault = e.Message;
                continue;
            }
            clickMd5[o.Index] = Md5Of(string.Join("\n", lines));
        }
        // Then each room, which may fault a sequence it plays.
        SeqFaults = new Dictionary<int, string>();
        HideRooms = new Dictionary<string, List<string[]>>();
        foreach (ScriptObject o in Objects)
            if (o.Fault == "" && o.Type == "CommonInteractionScene" && md5.ContainsKey(o.Index)) {
                string f = RoomCheck(o);
                if (f != "")
                    o.Fault = f;
            }
        // An op 13 or 14 whose ID no room that may play it has is a fault;
        // one that only some lack is noted: 0x437F30 then does nothing.
        foreach (KeyValuePair<string, List<string[]>> p in HideRooms) {
            string[] at = p.Key.Split(' ');
            int si = int.Parse(at[0]), r = int.Parse(at[1]);
            ScriptObject s = Objects[si];
            List<string> lacking = new List<string>();
            foreach (string[] x in p.Value)
                if (x[0] == "0")
                    lacking.Add(x[1]);
            string what = "step " + r + ": op " + Tag(s, r) + " names ID " + Field(s, r, 2);
            if (lacking.Count == p.Value.Count) {
                if (!SeqFaults.ContainsKey(si))
                    SeqFaults[si] = what + ", which no room that plays it has as a still picture or animation";
            } else if (lacking.Count > 0) {
                RoomNotes.Add(si + " " + s.Name + ": " + what + ", which " + string.Join(", ", lacking) + " lacks, so there it does nothing");
            }
        }
        foreach (KeyValuePair<int, string> p in SeqFaults)
            if (Objects[p.Key].Fault == "")
                Objects[p.Key].Fault = p.Value;
        // The items (WP-169).
        HashSet<int> items = new HashSet<int>();
        foreach (ScriptObject o in Objects)
            if (o.Type == "InventoryData" && TypeSizes[o.TypeIndex] == 8)
                for (int r = 0; r < o.Records; r++)
                    items.Add(Field(o, r, 0));
        foreach (ScriptObject o in Objects)
            if (o.Fault == "" && md5.ContainsKey(o.Index) && (o.Type == "Sequence" || o.Type == "LogicStatement"))
                o.Fault = ItemFault(o, items);
        foreach (ScriptObject o in Objects)
            if (o.Fault == "" && md5.ContainsKey(o.Index))
                rows.Add(new string[] { o.Index.ToString(), o.Name, o.Type, o.Records + " records, md5 " + md5[o.Index] });
        ClickRows = new List<string[]>();
        foreach (ScriptObject o in Objects)
            if (o.Fault == "" && clickMd5.ContainsKey(o.Index))
                ClickRows.Add(new string[] { o.Index.ToString(), o.Name, o.Type, o.Records + " records, md5 " + clickMd5[o.Index] });
        return rows;
    }
    // The CharacterWithSound rows RoomRows() made (WP-158).
    public List<string[]> ClickRows = new List<string[]>();

    // Record r of a CharacterWithSound as text.
    public string ClickLine(ScriptObject o, int r, List<Neighbour> near) {
        return "avatar " + Field(o, r, 0) + " " + Named(Field(o, r, 4), "snd", near);
    }

    // The toolbar's types (WP-159), as Jinx reads them: the ToolbarScene's
    // tags by the child scene's switch (0x444AAC; tag 0 the molecule's,
    // 0x444EF0), and the types they name. Gen 2 only, as RoomRows().
    public static readonly string[] ToolbarTypes = { "ToolbarScene", "ToolbarData", "InventorySlots", "InventoryData",
        "AnimationInstance", "Picture", "PictureWithoutLayer", "RawPictureList" };
    public static readonly Dictionary<string, int> ToolbarSizes = new Dictionary<string, int> {
        { "ToolbarScene", 10 }, { "ToolbarData", 20 }, { "InventorySlots", 28 }, { "InventoryData", 8 },
        { "AnimationInstance", 10 }, { "Picture", 10 }, { "PictureWithoutLayer", 8 }, { "RawPictureList", 10 },
    };
    public static readonly string[] ToolbarTags = { "obj:ToolbarData", "obj:Picture", "obj:Picture", "obj:InventorySlots",
        "obj:AnimationInstance", "obj:AnimationInstance", "obj:RawPictureList", "point", "obj:AvatarInstance",
        "obj:PictureWithoutLayer", "obj:InventoryData" };
    // An item's cursor is 0x8A + its number (0x43EE20); 12 is no item (0x443E50).
    public const int ItemCursorBase = 0x8A, NoItem = 12;

    // Record r of a toolbar type as text; a reference that doesn't land throws.
    public string ToolbarLine(ScriptObject o, int r, List<Neighbour> near) {
        switch (o.Type) {
        case "ToolbarScene": {
            int tag = Tag(o, r);
            if (tag >= ToolbarTags.Length)
                throw new ScriptFault("tag " + tag + ", which Jinx's reader doesn't have");
            if (ToolbarTags[tag] == "point")
                return tag + " (" + Field16(o, r, 2) + ", " + Field16(o, r, 4) + ")";
            return tag + " " + Named(Field(o, r, 2), ToolbarTags[tag], near);
        }
        case "ToolbarData":
            return "(" + Field16(o, r, 0) + ", " + Field16(o, r, 2) + ")-(" + Field16(o, r, 4) + ", " + Field16(o, r, 6) + ") shut at " +
                Field(o, r, 8) + ", a step every " + Field(o, r, 12) + " ms of " + Field(o, r, 16) + " px";
        case "InventorySlots":
            return "empty " + Named(Field(o, r, 0), "pict", near) + " full " + Named(Field(o, r, 4), "pict", near) + " at (" +
                Field16(o, r, 8) + ", " + Field16(o, r, 10) + ") (" + Field16(o, r, 12) + ", " + Field16(o, r, 14) + ") (" +
                Field16(o, r, 16) + ", " + Field16(o, r, 18) + ") (" + Field16(o, r, 20) + ", " + Field16(o, r, 22) + ") layers " +
                U16At(o, r, 24) + " " + U16At(o, r, 26);
        case "InventoryData":
            return "item " + Field(o, r, 0) + " " + Named(Field(o, r, 4), "pict", near) + " cursor " + (Field(o, r, 0) + ItemCursorBase);
        case "AnimationInstance":
            return Named(Field(o, r, 0), "obj:Animation", near) + " at (" + Field16(o, r, 4) + ", " + Field16(o, r, 6) + ") layer " + U16At(o, r, 8);
        case "Picture":
            return Named(Field(o, r, 0), "pict", near) + " at (" + Field16(o, r, 4) + ", " + Field16(o, r, 6) + ") layer " + U16At(o, r, 8);
        case "PictureWithoutLayer":
            return Named(Field(o, r, 0), "pict", near) + " at (" + Field16(o, r, 4) + ", " + Field16(o, r, 6) + ")";
        case "RawPictureList":
            return U16At(o, r, 0) + " " + Named(Field(o, r, 2), "pict", near) + " " + Field(o, r, 6);
        }
        throw new ScriptFault("not a toolbar type");
    }

    // The cursor IDs of the application's set (MummyApplication +0xBC), or
    // null if the archive has none.
    List<int> AppCursorIds() {
        if (ArchiveId != 0 || Objects.Length == 0 || Objects[0].Type != "MummyApplication")
            return null;
        int si = ObjectOf(Field(Objects[0], 0, 0xBC));
        if (si < 0 || si >= Objects.Length || Objects[si].Type != "CursorSet")
            return null;
        List<int> ids = new List<int>();
        for (int r = 0; r < Objects[si].Records; r++) {
            int ci = ObjectOf(Field(Objects[si], r, 0));
            if (ci >= 0 && ci < Objects.Length && Objects[ci].Type == "Cursor" && Objects[ci].Records > 0)
                ids.Add(Field(Objects[ci], 0, 0));
        }
        return ids;
    }

    // What is wrong with a toolbar object's records as a whole, or "".
    string ToolbarFault(ScriptObject o, List<int> cursors) {
        if (o.Records == 0)
            return "no records";
        if (o.Type == "ToolbarScene") {
            int[] seen = new int[ToolbarTags.Length];
            for (int r = 0; r < o.Records; r++)
                seen[Tag(o, r)]++;
            if (seen[0] != 1)
                return "tag 0 " + seen[0] + " times, not once";
            for (int t = 1; t < 10; t++)
                if (seen[t] > 1)
                    return "tag " + t + " " + seen[t] + " times";
        } else if (o.Type == "ToolbarData") {
            if (o.Records != 1)
                return o.Records + " records, not 1";
            if (Field(o, 0, 12) <= 0 || Field(o, 0, 16) <= 0)
                return "a step every " + Field(o, 0, 12) + " ms of " + Field(o, 0, 16) + " px";
        } else if (o.Type == "InventoryData") {
            for (int r = 0; r < o.Records; r++) {
                int item = Field(o, r, 0);
                if (item < 0 || item == NoItem)
                    return "record " + r + ": item " + item + ", which 0x443E50 takes as no item";
                if (cursors != null && !cursors.Contains(item + ItemCursorBase))
                    return "record " + r + ": item " + item + "'s cursor " + (item + ItemCursorBase) + " isn't in the application's cursor set";
            }
        }
        return "";
    }

    // One row per toolbar object (WP-159), as the engine logs it at resource
    // level 3: "toolbar <file> <Index> <Name> <Type> <n> records, md5 <md5>",
    // the MD5 of its records as ToolbarLine() gives them, joined by "\n".
    // Faulted objects get no line. ToolbarNote is set if the archive's
    // application has no cursor set, so the items' cursors aren't checked.
    public List<string[]> ToolbarRows(List<Neighbour> near) {
        List<string[]> rows = new List<string[]>();
        ToolbarNote = "";
        if (!IsGen2())
            return rows;
        List<int> cursors = AppCursorIds();
        if (cursors == null && Array.Exists(Objects, x => x.Type == "InventoryData"))
            ToolbarNote = "its application isn't a MummyApplication with a cursor set (+0xBC), so the items' cursors aren't checked";
        foreach (ScriptObject o in Objects) {
            if (o.Fault != "" || Array.IndexOf(ToolbarTypes, o.Type) < 0)
                continue;
            if (TypeSizes[o.TypeIndex] != ToolbarSizes[o.Type]) {
                o.Fault = "a " + o.Type + " of " + TypeSizes[o.TypeIndex] + " bytes, not " + ToolbarSizes[o.Type];
                continue;
            }
            List<string> lines = new List<string>();
            try {
                for (int r = 0; r < o.Records; r++) {
                    try { lines.Add(ToolbarLine(o, r, near)); }
                    catch (ScriptFault e) { throw new ScriptFault("record " + r + ": " + e.Message); }
                }
            } catch (ScriptFault e) {
                o.Fault = e.Message;
                continue;
            }
            string f = ToolbarFault(o, cursors);
            if (f != "") {
                o.Fault = f;
                continue;
            }
            rows.Add(new string[] { o.Index.ToString(), o.Name, o.Type, o.Records + " records, md5 " + Md5Of(string.Join("\n", lines)) });
        }
        return rows;
    }
    public string ToolbarNote = "";

    // A room's idle timer (0x42FF30) for some ticks, from a generator seeded
    // with seed, after RoomRows(); every avatar is taken as free (WP-158).
    public List<string> IdleTicks(ScriptObject room, int seed, int ticks, List<Neighbour> near) {
        List<string> avatars = new List<string>();
        List<bool> fidgets = new List<bool>();
        Dictionary<int, string> byId = new Dictionary<int, string>();
        foreach (ScriptObject list in TagObjects(room, 3))
            for (int r = 0; r < list.Records; r++) {
                ScriptObject a = Objects[ObjectOf(Field(list, r, 0))];
                int sprites, channels;
                List<int> labels;
                CheckAnimation(Objects[ObjectOf(AvatarValue(a, 1))], near, out sprites, out channels, out labels);
                avatars.Add(a.Name);
                // 0x42EF70: its animation has label 3, 4 or 5.
                fidgets.Add(labels.Contains(3) || labels.Contains(4) || labels.Contains(5));
                byId[AvatarValue(a, 0)] = a.Name;
            }
        // Tags 16 and 14's lines, and 17 and 15's sequences, each in order.
        Func<int, List<int[]>> lines = tag => {
            List<int[]> l = new List<int[]>();
            foreach (ScriptObject s in TagObjects(room, tag))
                for (int r = 0; r < s.Records; r++)
                    l.Add(new[] { Field(s, r, 0), Field(s, r, 4) });
            return l;
        };
        Func<int, List<int>> ids = tag => {
            List<int> l = new List<int>();
            foreach (ScriptObject s in TagObjects(room, tag))
                for (int r = 0; r < s.Records; r++)
                    l.Add(Field(s, r, 0));
            return l;
        };
        List<int[]> l16 = lines(16), l14 = lines(14);
        List<int> s17 = ids(17), s15 = ids(15);
        Func<int[], string> says = p => (byId.ContainsKey(p[0]) ? byId[p[0]] : "avatar " + p[0]) + " says " + Named(p[1], "snd", near);
        Generator g = new Generator(seed);
        List<string> output = new List<string>();
        int fidgetCount = 0, timeouts = 0;
        for (int k = 1; k <= ticks; k++) {
            string what;
            if (avatars.Count == 0) {
                what = "no avatars";
            } else if (fidgetCount < 4) {
                int i = g.Draw(0, avatars.Count - 1);
                what = fidgets[i] ? "fidget " + avatars[i] : avatars[i] + " has no fidgets";
                fidgetCount++;
            } else {
                if (timeouts == 0 && l16.Count > 0) {
                    what = says(l16[0]);
                } else if (g.Draw(0, 1) == 0) {
                    int n = l16.Count + l14.Count;
                    if (n == 0) {
                        what = "no lines";
                    } else {
                        int j = g.Draw(0, n - 1);
                        what = says(j < l16.Count ? l16[j] : l14[j - l16.Count]);
                    }
                } else {
                    int n = s17.Count + s15.Count;
                    if (n == 0) {
                        what = "no sequences";
                    } else {
                        int j = g.Draw(0, n - 1);
                        what = "sequence " + (j < s17.Count ? s17[j] : s15[j - s17.Count]);
                    }
                }
                fidgetCount = 0;
                timeouts++;
            }
            output.Add("idle tick " + k + ": " + what);
        }
        return output;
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

// Jinx's generator (0x42B800 seeds, 0x42B950 draws): Park-Miller, 16807 y
// mod 2^31 - 1 by Schrage's method, behind a 32-entry shuffle table (WP-156).
public class Generator {
    int _y, _out;
    int[] _table = new int[32];

    static int Step(int y) {
        y = 16807 * (y % 127773) - 2836 * (y / 127773);
        return y < 0 ? y + 2147483647 : y;
    }

    public Generator(int seed) {
        if (seed < 0) seed += 2147483647;
        if (seed == 0) seed = 1;
        _y = seed;
        for (int k = 0; k < 8; k++)
            _y = Step(_y);
        // 33 values, to +0x84 (the output) and then down the table to +4.
        _y = Step(_y);
        _out = _y;
        for (int k = 31; k >= 0; k--) {
            _y = Step(_y);
            _table[k] = _y;
        }
        _out = _table[0];
    }

    public int Draw(int lo, int hi) {
        int j = _out >> 26;
        _out = _table[j];
        _y = Step(_y);
        _table[j] = _y;
        return hi - lo == 2147483647 ? _out + lo : _out % (hi - lo + 1) + lo;
    }
}

// Jinx's deck (0x42BA60 makes it, 0x42BAB0 draws): 0 to n - 1, refilled and
// shuffled (0x42BB80, 0x42BB00) at the first draw and past the end. Only the
// first fill sets 0 to n - 1; later shuffles start from the last order. Each
// shuffle seeds a new generator; it never starts with the card drawn last.
public class Deck {
    int _n, _next;
    int _last;
    bool _started;
    int[] _cards;
    Func<int> _seed;

    public Deck(int n, Func<int> seed) {
        _n = n;
        _seed = seed;
    }

    public int Draw() {
        if (_n == 0)
            throw new ScriptFault("a deck of no cards");
        if (_started && ++_next < _n) {
            _last = _cards[_next];
            return _last;
        }
        if (!_started) {
            _cards = new int[_n];
            for (int k = 0; k < _n; k++)
                _cards[k] = k;
        }
        Generator g = new Generator(_seed());
        for (int k = 0; k < _n; k++) {
            int j = g.Draw(0, _n - 1);
            int t = _cards[k]; _cards[k] = _cards[j]; _cards[j] = t;
        }
        if (_started && _cards[0] == _last) {
            int t = _cards[0]; _cards[0] = _cards[_n - 1]; _cards[_n - 1] = t;
        }
        _next = 0;
        _started = true;
        _last = _cards[0];
        return _last;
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
        if ($o.Records -gt 1 -and $o.Type -notin [TerraGlyph151.ScriptArchive]::RoomTypes -and $o.Type -ne 'CharacterWithSound') { Write-Host "record ${r}:" }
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
            'LevelScene' {
                Write-Host "  background  $(& $name ($a.Field($o, $r, 0)) 'pict') (layer 100)"
                Write-Host "  0x04        $(& $name ($a.Field($o, $r, 4)) 'snd') (not read: music by analogy; Sign In's keeps playing)"
                for ($k = 0; $k -lt 3; $k++) {
                    Write-Host ('  0x{0:X2}        {1}, button {2}''s voice ({3})' -f (8 + 4 * $k), (& $name ($a.Field($o, $r, 8 + 4 * $k)) 'snd'), $k,
                        [TerraGlyph151.ScriptArchive]::LevelNames[$k])
                }
                Write-Host "  buttons     $(& $name ($a.Field($o, $r, 20)) 'obj:ThreeStateButton')"
            }
            { $_ -in 'ClueList', 'SuspectList' } {
                $want = if ($o.Type -eq 'ClueList') { 'obj:ClueInformation' } else { 'obj:SuspectInformation' }
                Write-Host ('  {0,2}  {1}' -f $r, (& $name ($a.Field($o, $r, 2)) $want))
            }
            'ClueInformation' {
                $rules = 'any level', 'Spooky only', 'not Spooky'
                $rule = $a.Field($o, $r, 28)
                $s = $a.Field($o, $r, 4)
                $who = if ($s -eq 5) { 'the final clue' } elseif ($s -ge 0 -and $s -le 4) { [TerraGlyph151.ScriptArchive]::SuspectNames[$s] } else { '?' }
                Write-Host "  clue $($a.Field($o, $r, 0))  suspect $s ($who)  rule $rule ($(if ($rule -ge 0 -and $rule -le 2) { $rules[$rule] } else { '?' }))"
                Write-Host "  at rest     $(& $name ($a.Field($o, $r, 8)) 'pict')"
                Write-Host "  pressed     $(& $name ($a.Field($o, $r, 12)) 'pict')"
                Write-Host "  mouse over  $(& $name ($a.Field($o, $r, 16)) 'pict')"
                Write-Host "  text        $(& $name ($a.Field($o, $r, 20)) 'obj:Picture')"
                Write-Host "  voice       $(& $name ($a.Field($o, $r, 24)) 'snd')"
            }
            'SuspectInformation' {
                $s = $a.Field($o, $r, 0)
                Write-Host "  suspect $s ($(if ($s -ge 0 -and $s -le 4) { [TerraGlyph151.ScriptArchive]::SuspectNames[$s] } else { '?' }))  button $($a.Field($o, $r, 4))  voice $(& $name ($a.Field($o, $r, 8)) 'snd')"
            }
            'DiaryScene' {
                # 0x449E70 (WP-163); the constructor doesn't read 0.
                Write-Host "  0x00        0x$(([uint32]($a.Field($o, $r, 0) -band 0xFFFFFFFFL)).ToString('X8')) (not read)"
                Write-Host "  buttons     $(& $name ($a.Field($o, $r, 4)) 'obj:ThreeStateButton')"
                Write-Host "  animation   $(& $name ($a.Field($o, $r, 8)) 'obj:AnimationInstance')"
                Write-Host "  pages       $(& $name ($a.Field($o, $r, 12)) 'obj:PageSetList')"
            }
            'GenericScene' {
                # 0x44DF40 (WP-167): the room's record, for the room base.
                Write-Host "  room        $(& $name ($a.Field($o, $r, 0)) 'obj:CommonInteractionScene')"
            }
            'PageSetList' {
                # 0x449C50 reads only the u16 at 2, a label of the scene's animation (WP-163).
                Write-Host "  page $($r + 1)  label $($a.Field16($o, $r, 2))  (0x00 $($a.Field16($o, $r, 0)), 4-9 not read)"
            }
            'SuspectsAndCluesScene' {
                # 0x45D520 (WP-160); the constructor doesn't read the music.
                Write-Host "  background  $(& $name ($a.Field($o, $r, 0)) 'pict')"
                Write-Host "  music       $(& $name ($a.Field($o, $r, 4)) 'snd') (not read)"
                Write-Host "  arrival     $(& $name ($a.Field($o, $r, 8)) 'snd')"
                Write-Host "  final clue  $(& $name ($a.Field($o, $r, 12)) 'snd')"
                Write-Host "  buttons     $(& $name ($a.Field($o, $r, 16)) 'obj:ThreeStateButton')"
                Write-Host "  idle        $(& $name ($a.Field($o, $r, 20)) 'obj:Sound'), with the final clue $(& $name ($a.Field($o, $r, 24)) 'obj:Sound'), after $($a.Field($o, $r, 28)) ms"
            }
            'QuitScene' {
                Write-Host "  background  $(& $name ($a.Field($o, $r, 0)) 'pict')"
                Write-Host "  0x04        $(& $name ($a.Field($o, $r, 4)) 'snd') (not read)"
                Write-Host "  buttons     $(& $name ($a.Field($o, $r, 8)) 'obj:ThreeStateButton')"
                Write-Host "  animation   $(& $name ($a.Field($o, $r, 12)) 'obj:Animation')"
                Write-Host "  Yes goes to scene $($a.Field($o, $r, 16))"
            }
            { $_ -in [TerraGlyph151.ScriptArchive]::RoomTypes -and $a.IsGen2() } {
                # The room types (WP-157): each record as the rooms' line hashes it.
                Write-Host ('  {0,3}  {1}' -f $r, $a.RoomLine($o, $r, $near))
            }
            { $_ -eq 'CharacterWithSound' -and $a.IsGen2() } {
                # WP-158: each record as the clicks' line hashes it.
                Write-Host ('  {0,3}  {1}' -f $r, $a.ClickLine($o, $r, $near))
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
$levelTypes = 'LevelScene', 'ClueList', 'ClueInformation', 'SuspectList', 'SuspectInformation'
$files = @(Get-ScriptFiles $Path)
if ($files.Count -eq 0) {
    Write-Error 'No MMFW Scripts archive (*.mms) found.' -ErrorAction Continue
    exit 2
}

if ($Mystery -ge 0) {
    if ($files.Count -ne 1 -or -not $Seeds) {
        Write-Error '-Mystery needs one archive and -Seeds.' -ErrorAction Continue
        exit 2
    }
    $a = [TerraGlyph151.ScriptArchive]::new($files[0].FullName)
    $near = Get-Neighbours $files[0]
    $a.CheckSizes()
    $a.CheckRefs($near)
    $null = $a.LevelRows($near)
    $queue = [System.Collections.Generic.Queue[int]]::new()
    foreach ($s in ($Seeds -split '[,\s]+' | Where-Object { $_ })) { $queue.Enqueue([int]$s) }
    try {
        Write-Host $a.Mystery($Mystery, $queue, $Culprit)
    } catch {
        $e = $_.Exception
        while ($e.InnerException) { $e = $e.InnerException }
        Write-Host "FAIL: $($e.Message)"
        exit 1
    }
    if ($queue.Count -gt 0) { Write-Host "note: $($queue.Count) seed(s) left over" }
    exit 0
}

if ($Mouths) {
    # An avatar's mouths over a line (WP-157): the sound's lip-sync bytes and
    # length from its sounds archive in the same folder (mmfw-sounds.md).
    if ($files.Count -ne 1 -or -not $Line) {
        Write-Error '-Mouths needs one archive and -Line.' -ErrorAction Continue
        exit 2
    }
    $a = [TerraGlyph151.ScriptArchive]::new($files[0].FullName)
    $near = Get-Neighbours $files[0]
    $a.CheckSizes()
    $a.CheckRefs($near)
    $null = $a.RoomRows($near)
    $i = $a.Find($Mouths)
    if ($i -lt 0 -or $a.Objects[$i].Type -ne 'Avatar') {
        Write-Host "FAIL: there is no Avatar $Mouths"
        exit 1
    }
    $o = $a.Objects[$i]
    if ($o.Fault) {
        Write-Host "FAIL $($o.Index) $($o.Name): $($o.Fault)"
        exit 1
    }
    $value = [uint32]0
    if (-not [uint32]::TryParse(($Line -replace '^0x', ''), [System.Globalization.NumberStyles]::HexNumber, $null, [ref]$value)) {
        Write-Host "FAIL: -Line $Line isn't a sound field in hex"
        exit 1
    }
    $id = [int]($value -shr 16)
    $member = [int]($value -band 0xFFFF)
    $archive = $near | Where-Object { $_.Tag -eq 'Sounds' -and $_.Id -eq $id } | Select-Object -First 1
    if (-not $archive -or $member -ge $archive.Count) {
        Write-Host "FAIL: -Line $Line lands in no sounds archive in the folder"
        exit 1
    }
    $bytes = [System.IO.File]::ReadAllBytes((Join-Path $files[0].DirectoryName $archive.File))
    $u16 = { param($p) [int]$bytes[$p] -shl 8 -bor $bytes[$p + 1] }
    $u32 = { param($p) [long](& $u16 $p) * 65536 + (& $u16 ($p + 2)) }
    $n = & $u16 0x22
    $block = 0x2A + 40 * $n
    $flags = $bytes[$block + 2 + $member]
    $lipCount = & $u32 ($block + 2 + 2 * $n + 4 * $member)
    $size = & $u32 ($block + 2 + 6 * $n + 4 * $member)
    $start = & $u32 (0x24 + 4 * $member)
    $rate = switch ($flags -band 3) { 0 { 11025 } 1 { 22050 } default { 44100 } }
    $channels = if ($flags -band 8) { 2 } else { 1 }
    $lengthMs = [long][math]::Floor(($size / (2 * $channels)) * 1000 / $rate)
    $lip = [byte[]]::new($lipCount)
    if ($lipCount -gt 0) { [Array]::Copy($bytes, $start, $lip, 0, $lipCount) }
    $tick = 0
    try {
        $digits = $a.Mouths($o, $lip, $lengthMs, [ref]$tick)
    } catch {
        $e = $_.Exception
        while ($e.InnerException) { $e = $e.InnerException }
        Write-Host "FAIL $($o.Index) $($o.Name): $($e.Message)"
        exit 1
    }
    Write-Host ('mouths {0} {1} {2}: {3} ms, {4} lip-sync bytes, {5} ticks of {6} ms, {7}' -f $o.Name, $archive.File, $member, $lengthMs,
        $lipCount, $digits.Length, $tick, $digits)
    exit 0
}

if ($Idle) {
    # A room's idle timer (WP-158), from a seed.
    $parts = @($Idle -split '[,\s]+' | Where-Object { $_ })
    if ($files.Count -ne 1 -or -not $Name -or $parts.Count -ne 2) {
        Write-Error '-Idle needs one archive, "<seed>,<ticks>" and -Name, a room.' -ErrorAction Continue
        exit 2
    }
    $a = [TerraGlyph151.ScriptArchive]::new($files[0].FullName)
    $near = Get-Neighbours $files[0]
    $a.CheckSizes()
    $a.CheckRefs($near)
    $null = $a.RoomRows($near)
    $i = $a.Find($Name)
    if ($i -lt 0 -or $a.Objects[$i].Type -ne 'CommonInteractionScene') {
        Write-Host "FAIL: there is no room $Name"
        exit 1
    }
    $o = $a.Objects[$i]
    if ($o.Fault) {
        Write-Host "FAIL $($o.Index) $($o.Name): $($o.Fault)"
        exit 1
    }
    try {
        foreach ($x in $a.IdleTicks($o, [int]$parts[0], [int]$parts[1], $near)) { Write-Host $x }
    } catch {
        $e = $_.Exception
        while ($e.InnerException) { $e = $e.InnerException }
        Write-Host "FAIL $($o.Index) $($o.Name): $($e.Message)"
        exit 1
    }
    exit 0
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
        $null = $a.LevelRows($near)
        $null = $a.SuspectsRows($near)
        $null = $a.DiaryRows($near)
        $null = $a.RoomRows($near)
        $null = $a.ToolbarRows($near)
        $null = $a.GenericRows($near)
        $null = $a.ChanceRows()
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
    $level = $a.LevelRows($near)
    $suspects = $a.SuspectsRows($near)
    $diary = $a.DiaryRows($near)
    $room = $a.RoomRows($near)
    $clicks = $a.ClickRows
    $toolbar = $a.ToolbarRows($near)
    $generic = $a.GenericRows($near)
    $chances = $a.ChanceRows()
    $sw.Stop()
    $failed = @($a.Objects | Where-Object Fault)
    foreach ($o in $failed) { Write-Host "FAIL $($f.Name) $($o.Index) $($o.Name): $($o.Fault)" }
    foreach ($x in $a.AnimFaults) { Write-Host "FAIL $($f.Name) $x" }
    foreach ($x in $a.EndJumps) { Write-Host "note $($f.Name) $x, which no frame has, so the animation ends there" }
    foreach ($x in $a.RoomNotes) { Write-Host "note $($f.Name) $x" }
    if ($a.ToolbarNote) { Write-Host "note $($f.Name) $($a.ToolbarNote)" }
    foreach ($x in $chances) { Write-Host "chance $($f.Name) $($x[0]) $($x[1]) $($x[2]) $($x[3])" }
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
        $level | ForEach-Object {
            [pscustomobject]@{ Index = [int]$_[0]; Name = $_[1]; Type = $_[2]; Fields = $_[3] }
        } | Export-Csv -LiteralPath (Join-Path $dir ($f.Name + '.level.csv')) -NoTypeInformation -Encoding utf8
        $room | ForEach-Object {
            [pscustomobject]@{ Index = [int]$_[0]; Name = $_[1]; Type = $_[2]; Fields = $_[3] }
        } | Export-Csv -LiteralPath (Join-Path $dir ($f.Name + '.rooms.csv')) -NoTypeInformation -Encoding utf8
        $clicks | ForEach-Object {
            [pscustomobject]@{ Index = [int]$_[0]; Name = $_[1]; Type = $_[2]; Fields = $_[3] }
        } | Export-Csv -LiteralPath (Join-Path $dir ($f.Name + '.clicks.csv')) -NoTypeInformation -Encoding utf8
        $toolbar | ForEach-Object {
            [pscustomobject]@{ Index = [int]$_[0]; Name = $_[1]; Type = $_[2]; Fields = $_[3] }
        } | Export-Csv -LiteralPath (Join-Path $dir ($f.Name + '.toolbar.csv')) -NoTypeInformation -Encoding utf8
        $suspects | ForEach-Object {
            [pscustomobject]@{ Index = [int]$_[0]; Name = $_[1]; Type = $_[2]; Fields = $_[3] }
        } | Export-Csv -LiteralPath (Join-Path $dir ($f.Name + '.suspects.csv')) -NoTypeInformation -Encoding utf8
        $diary | ForEach-Object {
            [pscustomobject]@{ Index = [int]$_[0]; Name = $_[1]; Type = $_[2]; Fields = $_[3] }
        } | Export-Csv -LiteralPath (Join-Path $dir ($f.Name + '.diary.csv')) -NoTypeInformation -Encoding utf8
        $generic | ForEach-Object {
            [pscustomobject]@{ Index = [int]$_[0]; Name = $_[1]; Type = $_[2]; Fields = $_[3] }
        } | Export-Csv -LiteralPath (Join-Path $dir ($f.Name + '.generic.csv')) -NoTypeInformation -Encoding utf8
        $chances | ForEach-Object {
            [pscustomobject]@{ Index = [int]$_[0]; Name = $_[1]; Type = $_[2]; Fields = $_[3] }
        } | Export-Csv -LiteralPath (Join-Path $dir ($f.Name + '.chance.csv')) -NoTypeInformation -Encoding utf8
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
        Level    = "$($level.Count)/$(@($a.Objects | Where-Object { $_.Type -in $levelTypes }).Count)"
        Rooms    = if ($a.IsGen2()) { "$($room.Count)/$(@($a.Objects | Where-Object { $_.Type -in [TerraGlyph151.ScriptArchive]::RoomTypes }).Count)" } else { 'Gen 3' }
        Clicks   = if ($a.IsGen2()) { "$($clicks.Count)/$(@($a.Objects | Where-Object Type -EQ 'CharacterWithSound').Count)" } else { 'Gen 3' }
        Toolbar  = if ($a.IsGen2()) { "$($toolbar.Count)/$(@($a.Objects | Where-Object { $_.Type -in [TerraGlyph151.ScriptArchive]::ToolbarTypes }).Count)" } else { 'Gen 3' }
        Suspects = "$($suspects.Count)/$(@($a.Objects | Where-Object Type -EQ 'SuspectsAndCluesScene').Count)"
        Diary    = "$($diary.Count)/$(@($a.Objects | Where-Object Type -EQ 'DiaryScene').Count)"
        Generic  = if ($a.IsGen2()) { "$($generic.Count)/$(@($a.Objects | Where-Object Type -EQ 'GenericScene').Count)" } else { 'Gen 3' }
        Chances  = if ($a.IsGen2()) { "$($chances.Count)/$(@($a.Objects | Where-Object Type -EQ 'CommonApplicationData').Count)" } else { 'Gen 3' }
        Seconds  = [Math]::Round($sw.Elapsed.TotalSeconds, 1)
    }
}
$rows | Format-Table -Property * -AutoSize | Out-String -Width 200 | Write-Host
Write-Host "$($files.Count) archive(s), $bad fault(s)"
if ($bad -gt 0) { exit 1 }
exit 0
