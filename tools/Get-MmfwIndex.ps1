<#
.SYNOPSIS
    List the members of TerraGlyph Gen 2/3 MMFW archives and check the index
    (WP-148).

.DESCRIPTION
    Reads the index of each MMFW archive given and checks it:

      - the magic "MMFW" at 0x00;
      - the 12-byte content tag at 0x04: " Films", " Sounds", " Pictures" or
        " Scripts", NUL-padded;
      - the marker at 0x10: "MM" 00 03 (big-endian numbers) or "II" 03 00
        (little-endian numbers);
      - the u16 member count at 0x22 and the count + 1 u32 offsets at 0x24:
        ascending, the first at or past the end of the index, the last equal
        to the file size.

    In the "MM" archives the 32-byte names start 2 bytes after the offset
    table, one a member, each NUL-padded. The "II" scripts archive has no
    names there (WP-148 D3); its members are listed by index (#0000...).

    Each member's size is the next offset minus its own. For each archive the
    script writes <archive>.index.csv beside it (or in -OutDir): index, name,
    offset, size. The CSV is the reference list the engine's level-2 member
    list is compared with. Archives are game data and the CSVs quote their
    member names: keep both local (tools/exes/ is gitignored).

    Layout: docs/formats/mmfw-container.md.

.PARAMETER Path
    Archive files, or folders whose *.MM? / *.mms files are probed.

.PARAMETER OutDir
    Where the CSVs go. Default: beside each archive.

.PARAMETER NoCsv
    Check and summarize only.

.PARAMETER Dump
    Also print a hex dump of bytes 0x00-0x23, the 2 bytes after the offset
    table, the first name record and the first 64 bytes after the names.

.EXAMPLE
    pwsh tools\Get-MmfwIndex.ps1 tools\exes\jinx

.EXAMPLE
    pwsh tools\Get-MmfwIndex.ps1 tools\exes\jinx\HD.MMA -Dump -NoCsv

.NOTES
    Exit codes: 0 every archive passed, 1 at least one failed a check, 2 no
    archive found.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0, ValueFromRemainingArguments = $true)]
    [string[]]$Path,

    [string]$OutDir,

    [switch]$NoCsv,

    [switch]$Dump
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$KnownTags = @('Films', 'Sounds', 'Pictures', 'Scripts')
$NameSize = 32

function Get-ArchiveFiles {
    param([string[]]$Paths)
    foreach ($p in $Paths) {
        $item = Get-Item -LiteralPath $p
        if ($item.PSIsContainer) {
            Get-ChildItem -LiteralPath $item.FullName -File |
                Where-Object { $_.Extension -match '^\.(mma|mmp|mmf|mms)$' } |
                Sort-Object Name
        } else {
            $item
        }
    }
}

function Read-UInt {
    param([byte[]]$Buf, [int]$Pos, [int]$Size, [bool]$BigEndian)
    $v = [uint64]0
    for ($i = 0; $i -lt $Size; $i++) {
        $b = if ($BigEndian) { $Buf[$Pos + $i] } else { $Buf[$Pos + $Size - 1 - $i] }
        $v = ($v -shl 8) -bor $b
    }
    return $v
}

function Format-Hex {
    param([byte[]]$Buf, [int]$Pos, [int]$Len)
    $Len = [Math]::Min($Len, $Buf.Length - $Pos)
    $lines = for ($row = 0; $row -lt $Len; $row += 16) {
        $n = [Math]::Min(16, $Len - $row)
        $bytes = $Buf[($Pos + $row)..($Pos + $row + $n - 1)]
        $hex = ($bytes | ForEach-Object { $_.ToString('X2') }) -join ' '
        $asc = -join ($bytes | ForEach-Object { if ($_ -ge 0x20 -and $_ -lt 0x7F) { [char]$_ } else { '.' } })
        '  0x{0:X6}  {1,-47}  {2}' -f ($Pos + $row), $hex, $asc
    }
    return $lines -join "`n"
}

function Read-Bytes {
    param([System.IO.FileStream]$Fs, [long]$Pos, [int]$Len)
    $buf = [byte[]]::new($Len)
    $Fs.Position = $Pos
    $got = 0
    while ($got -lt $Len) {
        $n = $Fs.Read($buf, $got, $Len - $got)
        if ($n -le 0) { break }
        $got += $n
    }
    if ($got -lt $Len) { return $buf[0..([Math]::Max(0, $got - 1))] }
    return $buf
}

function Test-MmfwArchive {
    param([System.IO.FileInfo]$File)

    $faults = [System.Collections.Generic.List[string]]::new()
    $r = [ordered]@{
        Archive  = $File.Name
        Tag      = ''
        Order    = ''
        Members  = 0
        FileSize = $File.Length
        LastOff  = 0
        Names    = ''
        Result   = 'FAIL'
        Faults   = ''
    }
    $members = @()

    $fs = [System.IO.File]::OpenRead($File.FullName)
    try {
        if ($File.Length -lt 0x24) {
            $faults.Add("file is $($File.Length) bytes, shorter than the 0x24-byte header")
            $r.Faults = $faults -join '; '
            return [pscustomobject]@{ Summary = [pscustomobject]$r; Members = $members }
        }
        $hdr = Read-Bytes $fs 0 0x24

        $magic = [System.Text.Encoding]::ASCII.GetString($hdr, 0, 4)
        if ($magic -ne 'MMFW') { $faults.Add("magic is '$magic', not 'MMFW'") }

        $tagBytes = $hdr[4..15]
        $tagText = [System.Text.Encoding]::ASCII.GetString($tagBytes).TrimEnd([char]0)
        $tag = $tagText.Trim()
        $r.Tag = $tag
        if ($tagText -notmatch '^ \S' -or $KnownTags -notcontains $tag) {
            $faults.Add("tag '$tagText' is not one of: $($KnownTags -join ', ')")
        }
        $padStart = 1 + $tag.Length
        for ($i = $padStart; $i -lt 12; $i++) {
            if ($tagBytes[$i] -ne 0) { $faults.Add('tag is not NUL-padded'); break }
        }

        $m = $hdr[16..19]
        $big = $null
        if ($m[0] -eq 0x4D -and $m[1] -eq 0x4D -and $m[2] -eq 0x00 -and $m[3] -eq 0x03) {
            $big = $true; $r.Order = 'BE'
        } elseif ($m[0] -eq 0x49 -and $m[1] -eq 0x49 -and $m[2] -eq 0x03 -and $m[3] -eq 0x00) {
            $big = $false; $r.Order = 'LE'
        } else {
            $faults.Add(('marker at 0x10 is {0}, not MM 00 03 or II 03 00' -f (($m | ForEach-Object { $_.ToString('X2') }) -join ' ')))
            $r.Faults = $faults -join '; '
            return [pscustomobject]@{ Summary = [pscustomobject]$r; Members = $members }
        }

        $count = [int](Read-UInt $hdr 0x22 2 $big)
        $r.Members = $count
        $tableEnd = 0x24 + 4 * ($count + 1)
        if ($tableEnd -gt $File.Length) {
            $faults.Add("offset table for $count members ends at 0x$($tableEnd.ToString('X')), past the file's end")
            $r.Faults = $faults -join '; '
            return [pscustomobject]@{ Summary = [pscustomobject]$r; Members = $members }
        }
        $tbl = Read-Bytes $fs 0x24 (4 * ($count + 1))
        $offs = [long[]]::new($count + 1)
        for ($i = 0; $i -le $count; $i++) { $offs[$i] = [long](Read-UInt $tbl (4 * $i) 4 $big) }
        $r.LastOff = $offs[$count]

        for ($i = 0; $i -lt $count; $i++) {
            if ($offs[$i + 1] -lt $offs[$i]) {
                $faults.Add("offset $($i + 1) (0x$($offs[$i + 1].ToString('X'))) is below offset $i (0x$($offs[$i].ToString('X')))")
                break
            }
        }
        if ($offs[$count] -ne $File.Length) {
            $faults.Add("last offset 0x$($offs[$count].ToString('X')) is not the file size 0x$($File.Length.ToString('X'))")
        }

        $namesStart = $tableEnd + 2
        $namesEnd = $namesStart + $NameSize * $count
        $names = [string[]]::new($count)
        $hasNames = $big
        if ($hasNames) {
            $r.Names = '32-byte'
            if ($count -gt 0 -and $offs[0] -lt $namesEnd) {
                $faults.Add("first member at 0x$($offs[0].ToString('X')) starts inside the names (they end at 0x$($namesEnd.ToString('X')))")
            }
            if ($namesEnd -gt $File.Length) {
                $faults.Add('the names run past the file''s end')
                $hasNames = $false
            }
        } else {
            $r.Names = 'none (by index)'
            if ($count -gt 0 -and $offs[0] -lt $tableEnd) {
                $faults.Add("first member at 0x$($offs[0].ToString('X')) starts inside the offset table")
            }
        }

        if ($hasNames -and $count -gt 0) {
            $nb = Read-Bytes $fs $namesStart ($NameSize * $count)
            $seen = @{}
            for ($i = 0; $i -lt $count; $i++) {
                $rec = $nb[($i * $NameSize)..($i * $NameSize + $NameSize - 1)]
                $nul = [Array]::IndexOf([byte[]]$rec, [byte]0)
                if ($nul -lt 0) {
                    $faults.Add("name record $i has no NUL in its $NameSize bytes")
                    $nul = $NameSize
                }
                $name = [System.Text.Encoding]::ASCII.GetString($rec, 0, $nul)
                if ($name.Length -eq 0) { $faults.Add("name record $i is empty") }
                $key = $name.ToLowerInvariant()
                if ($seen.ContainsKey($key)) {
                    $faults.Add("name '$name' (record $i) repeats record $($seen[$key])")
                } else {
                    $seen[$key] = $i
                }
                $names[$i] = $name
            }
        } else {
            for ($i = 0; $i -lt $count; $i++) { $names[$i] = '#{0:D4}' -f $i }
        }

        $members = for ($i = 0; $i -lt $count; $i++) {
            [pscustomobject]@{
                Index  = $i
                Name   = $names[$i]
                Offset = $offs[$i]
                Size   = $offs[$i + 1] - $offs[$i]
            }
        }

        if ($Dump) {
            Write-Host ("`n== {0} ({1}, {2}, {3} members)" -f $File.Name, $r.Tag, $r.Order, $count)
            Write-Host 'Header 0x00-0x23:'
            Write-Host (Format-Hex $hdr 0 0x24)
            Write-Host ("First offsets: {0}" -f (($offs[0..([Math]::Min(3, $count))] | ForEach-Object { '0x' + $_.ToString('X') }) -join ' '))
            $tail = Read-Bytes $fs ($tableEnd - 4) (4 + 2 + 2 * $NameSize)
            Write-Host ("Last offset, the 2 bytes after the table, then {0} bytes:" -f (2 * $NameSize))
            Write-Host (Format-Hex $tail 0 $tail.Length).Replace('0x', '+0x')
            Write-Host ("  (the +0x000000 row starts at file offset 0x{0:X})" -f ($tableEnd - 4))
            if ($big) {
                $after = Read-Bytes $fs $namesEnd ([Math]::Min(96, [Math]::Max(0, $offs[0] - $namesEnd)))
                Write-Host ("After the names (0x{0:X}) to the first member (0x{1:X}), {2} bytes; first 96:" -f $namesEnd, $offs[0], ($offs[0] - $namesEnd))
                if ($after.Length -gt 0) { Write-Host (Format-Hex $after 0 $after.Length).Replace('0x', '+0x') }
            } else {
                $after = Read-Bytes $fs $tableEnd ([Math]::Min(96, [Math]::Max(0, $offs[0] - $tableEnd)))
                Write-Host ("After the table (0x{0:X}) to the first member (0x{1:X}), {2} bytes; first 96:" -f $tableEnd, $offs[0], ($offs[0] - $tableEnd))
                if ($after.Length -gt 0) { Write-Host (Format-Hex $after 0 $after.Length).Replace('0x', '+0x') }
            }
        }
    } finally {
        $fs.Dispose()
    }

    if ($faults.Count -eq 0) { $r.Result = 'PASS' }
    $r.Faults = $faults -join '; '
    return [pscustomobject]@{ Summary = [pscustomobject]$r; Members = $members }
}

$files = @(Get-ArchiveFiles $Path)
if ($files.Count -eq 0) {
    Write-Error 'No MMFW archive (*.MMA, *.MMP, *.MMF, *.mms) found.' -ErrorAction Continue
    exit 2
}
if ($OutDir -and -not $NoCsv) { New-Item -ItemType Directory -Force -Path $OutDir | Out-Null }

$summaries = foreach ($f in $files) {
    $res = Test-MmfwArchive $f
    if (-not $NoCsv -and $res.Members.Count -gt 0) {
        $dir = if ($OutDir) { $OutDir } else { $f.DirectoryName }
        $csv = Join-Path $dir ($f.Name + '.index.csv')
        $res.Members | Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding utf8
    }
    $res.Summary
}

$summaries | Format-Table Archive, Tag, Order, Members, FileSize, LastOff, Names, Result -AutoSize | Out-String -Width 200 | Write-Host
$failed = @($summaries | Where-Object Result -ne 'PASS')
foreach ($s in $failed) { Write-Host ("FAIL {0}: {1}" -f $s.Archive, $s.Faults) }
Write-Host ("{0} archive(s), {1} passed, {2} failed" -f $summaries.Count, ($summaries.Count - $failed.Count), $failed.Count)
if ($failed.Count -gt 0) { exit 1 }
exit 0
