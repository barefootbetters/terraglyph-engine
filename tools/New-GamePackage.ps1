#Requires -Version 7
<#
.SYNOPSIS
    Builds a TV game-data package (a deflate zip) from a runtime file list and
    a source folder, and prints its manifest entry (WP-134).

.DESCRIPTION
    The step between a disc and the zip the Google TV app installs
    (WP-085, hardened in WP-096; format in docs/reference/tv-package-manifest.md).

    1. Reads a runtime file list written by New-RuntimeFileList.ps1
       (tools/packages/<id>.json: each file's name, size and SHA-256).
    2. Finds each listed file in the source folder (a mounted disc, its
       scooby\ folder, or an extracted copy of either) and checks its size and
       SHA-256. A missing file or any mismatch stops the build before the zip
       is started. Extra files in the source are ignored: only listed files
       are packaged.
    3. Writes <OutDir>\<id>-<version>.zip with every file under the list's
       root folder (scooby/), deflate at the smallest size, in the list's
       order. Every entry carries the same fixed timestamp (2001-01-01
       00:00), so the same files always give the same zip. The zip is written
       as <name>.partial and renamed only when complete; an existing zip of
       that name is never overwritten.
    4. Re-reads the finished zip and checks each entry's name, size and
       SHA-256 against the list again.
    5. Prints the manifest entry: id, title, version, size, sha256, url
       (a placeholder unless -Url is given) and installedSize (the sum of the
       zip's uncompressed file sizes; the zip holds no directory entries),
       plus engineid and gameid when the list has them (WP-145: they place a
       package that isn't installed in the test build's library).

    Game data never goes in git: the script refuses an -OutDir inside a git
    work tree. It uploads nothing.

.PARAMETER List
    A runtime file list (tools/packages/<id>.json).

.PARAMETER Source
    The folder holding the game files: a mounted disc root (H:\), its scooby\
    folder, or an extracted copy of either.

.PARAMETER Version
    The package's own revision (manifest `version`), not the game's.
    Default 1.

.PARAMETER OutDir
    Where the zip goes. Default C:\pcloud\scooby-engine\packages.

.PARAMETER Url
    The HTTPS URL to print in the manifest entry. Without it the entry
    carries a placeholder to fill in once the package is hosted.

.PARAMETER ManifestFile
    Optional: also write the entry, wrapped in a format-1 manifest, to this
    file (outside git; it holds no game data, but its URL may be private).

.EXAMPLE
    ./tools/New-GamePackage.ps1 -List tools/packages/showdown-en-aug2001.json -Source H:\
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $List,
    [Parameter(Mandatory)] [string] $Source,
    [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]{0,31}$')] [string] $Version = '1',
    [string] $OutDir = 'C:\pcloud\scooby-engine\packages',
    [string] $Url,
    [string] $ManifestFile
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

function Get-Sha256Hex([System.IO.Stream] $stream) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { return [Convert]::ToHexString($sha.ComputeHash($stream)).ToLowerInvariant() }
    finally { $sha.Dispose() }
}

# --- The list ---------------------------------------------------------------
$spec = Get-Content -LiteralPath $List -Raw | ConvertFrom-Json
if ($spec.format -ne 1) { throw "Unknown list format '$($spec.format)' in $List" }
if ($spec.id -notmatch '^[a-z0-9][a-z0-9._-]{0,63}$') { throw "Bad package id '$($spec.id)' in $List" }
if ($spec.root -notmatch '^[A-Za-z0-9._-]+$') { throw "Bad root '$($spec.root)' in $List" }
# Optional (WP-145): the ScummVM engine and game ids the package detects as.
$engineId = if ($spec.PSObject.Properties['engineid']) { [string]$spec.engineid } else { $null }
$gameId = if ($spec.PSObject.Properties['gameid']) { [string]$spec.gameid } else { $null }
if ([bool]$engineId -ne [bool]$gameId) { throw "$List has only one of engineid and gameid; give both or neither" }
if ($engineId -and ($engineId -notmatch '^[a-z0-9_]+$' -or $gameId -notmatch '^[a-z0-9_-]+$')) { throw "Bad engineid/gameid '$engineId'/'$gameId' in $List" }
$files = @($spec.files)
if (-not $files.Count) { throw "No files in $List" }
$seen = @{}
foreach ($f in $files) {
    if ($f.name -notmatch '^[A-Za-z0-9._-]+$') { throw "Bad file name '$($f.name)' in $List" }
    if ($f.sha256 -notmatch '^[0-9a-f]{64}$') { throw "Bad SHA-256 for $($f.name) in $List" }
    if ($seen.ContainsKey($f.name.ToUpperInvariant())) { throw "Duplicate file $($f.name) in $List" }
    $seen[$f.name.ToUpperInvariant()] = $true
}
$listTotal = [long]0; foreach ($f in $files) { $listTotal += [long]$f.size }
if ($files.Count -ne $spec.fileCount -or $listTotal -ne [long]$spec.totalSize) {
    throw "$List is inconsistent: $($files.Count) files / $listTotal bytes listed, header says $($spec.fileCount) / $($spec.totalSize)"
}

# --- Where the zip goes -----------------------------------------------------
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$OutDir = (Resolve-Path -LiteralPath $OutDir).Path
$inGit = & git -C $OutDir rev-parse --is-inside-work-tree 2>$null
if ($LASTEXITCODE -eq 0 -and $inGit -eq 'true') {
    throw "$OutDir is inside a git work tree. Game data never goes in git; pick a folder outside every repo."
}
$global:LASTEXITCODE = 0   # git's "not a repository" (128) is the expected answer; don't leak it as ours
$zipName = "$($spec.id)-$Version.zip"
$zipPath = Join-Path $OutDir $zipName
if (Test-Path -LiteralPath $zipPath) { throw "$zipPath already exists. Bump -Version, or move the old zip away first." }

# --- The source -------------------------------------------------------------
$srcDir = Join-Path $Source $spec.root
if (-not (Test-Path -LiteralPath $srcDir -PathType Container)) { $srcDir = $Source }
if (-not (Test-Path -LiteralPath $srcDir -PathType Container)) { throw "No folder at $Source" }
$onDisk = @{}
foreach ($i in Get-ChildItem -LiteralPath $srcDir -File -Force) { $onDisk[$i.Name.ToUpperInvariant()] = $i }

Write-Host "Checking $($files.Count) files in $srcDir against $List ..."
$problems = [System.Collections.Generic.List[string]]::new()
foreach ($f in $files) {
    $item = $onDisk[$f.name.ToUpperInvariant()]
    if (-not $item) { $problems.Add("missing: $($f.name)"); continue }
    if ($item.Length -ne [long]$f.size) { $problems.Add("size: $($f.name) is $($item.Length), list says $($f.size)"); continue }
    $s = [System.IO.File]::OpenRead($item.FullName)
    try { $h = Get-Sha256Hex $s } finally { $s.Dispose() }
    if ($h -ne $f.sha256) { $problems.Add("SHA-256: $($f.name) is $h, list says $($f.sha256)") }
}
if ($problems.Count) {
    throw "Refused: the source doesn't match the list.`n  " + ($problems -join "`n  ")
}
$extra = @($onDisk.Keys | Where-Object { -not $seen.ContainsKey($_) } | ForEach-Object { $onDisk[$_].Name } | Sort-Object)
if ($extra.Count) { Write-Host "Not packaged (not in the list): $($extra -join ', ')" }

# --- The zip ----------------------------------------------------------------
$stamp = [DateTimeOffset]::new(2001, 1, 1, 0, 0, 0, [TimeSpan]::Zero)
$partial = "$zipPath.partial"
Remove-Item -LiteralPath $partial -Force -ErrorAction SilentlyContinue
Write-Host "Writing $zipPath ..."
try {
    $fs = [System.IO.File]::Open($partial, [System.IO.FileMode]::CreateNew)
    $zip = [System.IO.Compression.ZipArchive]::new($fs, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($f in $files) {
            $item = $onDisk[$f.name.ToUpperInvariant()]
            $entry = $zip.CreateEntry("$($spec.root)/$($f.name)", [System.IO.Compression.CompressionLevel]::SmallestSize)
            $entry.LastWriteTime = $stamp
            $in = [System.IO.File]::OpenRead($item.FullName)
            $out = $entry.Open()
            try { $in.CopyTo($out, 1MB) } finally { $out.Dispose(); $in.Dispose() }
        }
    } finally { $zip.Dispose(); $fs.Dispose() }

    # Read it back: every entry, its name, size and SHA-256, and nothing else.
    Write-Host 'Re-reading the zip ...'
    $installed = [long]0
    $zr = [System.IO.Compression.ZipFile]::OpenRead($partial)
    try {
        if ($zr.Entries.Count -ne $files.Count) { throw "The zip has $($zr.Entries.Count) entries, the list $($files.Count)" }
        for ($i = 0; $i -lt $files.Count; $i++) {
            $e = $zr.Entries[$i]; $f = $files[$i]
            if ($e.FullName -cne "$($spec.root)/$($f.name)") { throw "Entry $i is $($e.FullName), expected $($spec.root)/$($f.name)" }
            if ($e.Length -ne [long]$f.size) { throw "$($e.FullName): $($e.Length) bytes in the zip, $($f.size) listed" }
            $s = $e.Open()
            try { $h = Get-Sha256Hex $s } finally { $s.Dispose() }
            if ($h -ne $f.sha256) { throw "$($e.FullName): SHA-256 in the zip is $h, listed $($f.sha256)" }
            $installed += $e.Length
        }
    } finally { $zr.Dispose() }
    Move-Item -LiteralPath $partial -Destination $zipPath
} catch {
    Remove-Item -LiteralPath $partial -Force -ErrorAction SilentlyContinue
    throw
}

# --- The manifest entry -----------------------------------------------------
$zs = [System.IO.File]::OpenRead($zipPath)
try { $zipSha = Get-Sha256Hex $zs } finally { $zs.Dispose() }
$entry = [ordered]@{
    id            = $spec.id
    title         = $spec.title
    version       = $Version
    size          = (Get-Item -LiteralPath $zipPath).Length
    sha256        = $zipSha
    url           = if ($Url) { $Url } else { "https://<host>/packages/$($spec.id)/$Version/$zipName" }
    installedSize = $installed
}
if ($engineId) {
    $entry.engineid = $engineId
    $entry.gameid = $gameId
}
if ($ManifestFile) {
    $m = [ordered]@{ format = 1; packages = @($entry) }
    $json = ($m | ConvertTo-Json -Depth 4) -replace "`r`n", "`n"
    [System.IO.File]::WriteAllText($ManifestFile, $json + "`n", [System.Text.UTF8Encoding]::new($false))
    Write-Host "Manifest written to $ManifestFile"
}

Write-Host ("Built {0}: {1:N0} bytes, installs to {2:N0} bytes ({3:P1} smaller)" -f $zipName, $entry.size, $installed, (1 - $entry.size / $installed))
Write-Host 'Manifest entry (format 1):'
($entry | ConvertTo-Json) -replace "`r`n", "`n"
