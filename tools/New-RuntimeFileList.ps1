#Requires -Version 7
<#
.SYNOPSIS
    Writes a Gen 1 game's runtime file list (name, size, SHA-256) from its
    disc's scooby\ folder (WP-134).

.DESCRIPTION
    Applies the runtime-set rule of the ISO-free feasibility study, section D
    (docs/reference/iso-free-execution-feasibility-2026-11-28.md):

      kept:     Scooby.exe, TGIFILE.ART, object.ini, Sfx.dat, Voice.dat,
                Music.dat, and every BK.NNN movie
      left out: Scooby.eng and binkw32.dll (never opened by the engine)

    Only scooby\ is read, so the disc root's INSTALL\, AOL\, messagemate\ and
    *.cd markers never enter the list. Any other file in scooby\ stops the
    script: a disc that holds something the rule doesn't name needs a person
    to decide, not a guess.

    Names are kept as the disc spells them (Phantom's are upper case). Files
    are sorted by name, ordinal and case-insensitive, and the JSON is written
    with LF line endings and no timestamps, so two runs on the same disc give
    the same bytes.

    The list holds hashes only. It is safe to commit; the files it names are
    not.

.PARAMETER Source
    The disc root (a mounted ISO such as H:\) or its scooby\ folder.

.PARAMETER Id
    The package id, per the study's section K: an edition, not a version
    (for example showdown-en-aug2001).

.PARAMETER Title
    The title shown in the TV app's package list.

.PARAMETER Image
    Optional: the disc image the files came from. Its name, size and SHA-256
    go in the list as provenance (hashing a 600 MB image takes a few seconds).

.PARAMETER OutFile
    Where to write the list. Default: tools/packages/<Id>.json.

.EXAMPLE
    $img = Mount-DiskImage -ImagePath 'C:\pcloud\scooby-engine\Scooby Doo Showdown in Ghost Town.iso' -Access ReadOnly -PassThru
    $drive = ($img | Get-Volume).DriveLetter
    ./tools/New-RuntimeFileList.ps1 -Source "${drive}:\" -Id showdown-en-aug2001 `
        -Title 'Scooby-Doo! Showdown in Ghost Town (English, Aug 2001)' `
        -Image 'C:\pcloud\scooby-engine\Scooby Doo Showdown in Ghost Town.iso'
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $Source,
    [Parameter(Mandatory)] [ValidatePattern('^[a-z0-9][a-z0-9._-]{0,63}$')] [string] $Id,
    [Parameter(Mandatory)] [string] $Title,
    [string] $Image,
    [string] $OutFile
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$KeepNames = @('Scooby.exe', 'TGIFILE.ART', 'object.ini', 'Sfx.dat', 'Voice.dat', 'Music.dat')
$KeepPattern = '^BK\.\d{3}$'
$LeaveOut = @('Scooby.eng', 'binkw32.dll')

$dir = Join-Path $Source 'scooby'
if (-not (Test-Path -LiteralPath $dir -PathType Container)) { $dir = $Source }
if (-not (Test-Path -LiteralPath (Join-Path $dir 'TGIFILE.ART'))) {
    throw "No TGIFILE.ART in '$Source' or its scooby\ folder: not a Gen 1 game folder."
}

$entries = Get-ChildItem -LiteralPath $dir -Force
$subdirs = @($entries | Where-Object PSIsContainer)
if ($subdirs) { throw "Unexpected folder(s) in ${dir}: $($subdirs.Name -join ', ')" }

$kept = [System.Collections.Generic.List[object]]::new()
$leftOut = [System.Collections.Generic.List[string]]::new()
$unknown = [System.Collections.Generic.List[string]]::new()
foreach ($f in $entries) {
    $n = $f.Name
    if (($KeepNames -contains $n) -or ($n -match $KeepPattern)) { $kept.Add($f) }   # -contains and -match ignore case
    elseif ($LeaveOut -contains $n) { $leftOut.Add($n) }
    else { $unknown.Add($n) }
}
if ($unknown.Count) { throw "File(s) the runtime-set rule doesn't name, in ${dir}: $($unknown -join ', ')" }
foreach ($k in $KeepNames) {
    if (-not ($kept | Where-Object { $_.Name -eq $k })) { throw "Required file missing from ${dir}: $k" }
}
if (-not ($kept | Where-Object { $_.Name -match $KeepPattern })) { throw "No BK.NNN movies in $dir" }

$sorted = $kept | Sort-Object { $_.Name.ToUpperInvariant() } -Culture ([cultureinfo]::InvariantCulture)
$files = foreach ($f in $sorted) {
    [ordered]@{
        name   = $f.Name
        size   = [long]$f.Length
        sha256 = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    }
}
$total = ($files | ForEach-Object { $_.size } | Measure-Object -Sum).Sum

$list = [ordered]@{
    format     = 1
    id         = $Id
    title      = $Title
    generation = 1
    root       = 'scooby'
    rule       = 'docs/reference/iso-free-execution-feasibility-2026-11-28.md#d-resource-dependency-findings-gen-1'
}
if ($Image) {
    $img = Get-Item -LiteralPath $Image
    $list.source = [ordered]@{
        image  = $img.Name
        size   = [long]$img.Length
        sha256 = (Get-FileHash -LiteralPath $img.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    }
}
$list.leftOut = @($leftOut | Sort-Object { $_.ToUpperInvariant() })
$list.fileCount = $files.Count
$list.totalSize = [long]$total
$list.files = @($files)

if (-not $OutFile) { $OutFile = Join-Path $PSScriptRoot "packages/$Id.json" }
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $OutFile) | Out-Null
$json = ($list | ConvertTo-Json -Depth 5) -replace "`r`n", "`n"
[System.IO.File]::WriteAllText($OutFile, $json + "`n", [System.Text.UTF8Encoding]::new($false))

"{0}: {1} files, {2:N0} bytes -> {3}" -f $Id, $files.Count, $total, $OutFile
if ($leftOut.Count) { "Left out (in scooby\, not runtime): $($leftOut -join ', ')" }
