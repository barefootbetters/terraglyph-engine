#Requires -Version 7
<#
.SYNOPSIS
    Opens the TV app's re-skin (the tvapp theme, WP-104) in the Windows
    ScummVM build, so its screens can be captured on the desktop.

.DESCRIPTION
    1. Copies the identity assets (tvAppAssetsDir) out of WSL into a local
       preview folder: the theme zip, the grid icon pack and tvapp.ini.
    2. Writes a preview scummvm.ini in that folder and lays tvapp.ini's
       [defaults] over its [scummvm] section, so the desktop gets what the TV
       gets (theme, gui_scale, app_name, D-pad focus, grid launcher). Games
       added in the preview stay in that ini between runs. Your real
       %APPDATA%\ScummVM\scummvm.ini is never read or written.
    3. Starts scummvm.exe on it at TV size, with a log file.

    In ScummVM, Alt+S saves a clean screenshot (no window chrome) to
    Pictures\ScummVM Screenshots\.

.PARAMETER Exe
    The ScummVM build to run. It needs the WP-104 mechanism commits (fork
    merge 27aa9f9a71) for app_name and the About header, PNG (the grid's icon
    pack; without it ScummVM stops with "No PNG support compiled") and
    FreeType2 (the theme's Raleway TTFs). Omitted, the newest scummvm.exe under
    C:\dev\scummvm and C:\claude-worktrees that has all three is used.

.PARAMETER Reset
    Start the preview ini over (drops games added in earlier previews).

.EXAMPLE
    pwsh -File tools\Start-TvAppPreview.ps1
#>
[CmdletBinding()]
param(
    [string] $Exe,
    [string] $WslDistro  = 'Ubuntu',
    [string] $AssetsDir  = '/opt/build/tv-app-identity/assets',
    [string] $PreviewDir = (Join-Path $env:LOCALAPPDATA 'tvapp-preview'),
    [string] $MsysBin    = 'C:\msys64\ucrt64\bin',
    [int]    $Width      = 1920,
    [int]    $Height     = 1080,
    [switch] $Reset
)

$ErrorActionPreference = 'Stop'

# The MSYS2 build loads SDL and the UCRT runtime from the UCRT64 bin folder;
# without it on PATH Windows stops at a missing-DLL dialog.
if (-not (Test-Path (Join-Path $MsysBin 'SDL2.dll'))) { throw "SDL2.dll not found in $MsysBin (MSYS2 UCRT64 installed?)" }
$env:PATH = "$MsysBin;$env:PATH"

function Test-PreviewBuild([string] $Path) {
    $features = (& $Path --version 2>$null | Select-String 'Features compiled in').Line
    if ($features -notmatch '\bPNG\b' -or $features -notmatch '\bFreeType2\b') { return $false }
    # The checkout the exe sits in (or its build folder's parent) must have WP-104.
    foreach ($dir in (Split-Path $Path), (Split-Path (Split-Path $Path))) {
        git -C $dir rev-parse --git-dir *> $null
        if ($LASTEXITCODE -eq 0) {
            git -C $dir merge-base --is-ancestor 27aa9f9a71 HEAD *> $null
            return ($LASTEXITCODE -eq 0)
        }
    }
    return $false
}

if ($Exe) {
    if (-not (Test-Path $Exe)) { throw "ScummVM build not found: $Exe" }
    if (-not (Test-PreviewBuild $Exe)) { throw "$Exe lacks PNG, FreeType2 or the WP-104 commits (scummvm.exe --version lists the features)" }
} else {
    $Exe = Get-ChildItem 'C:\dev\scummvm', 'C:\claude-worktrees' -Filter scummvm.exe -Recurse -Depth 3 -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending |
        Where-Object { Test-PreviewBuild $_.FullName } |
        Select-Object -First 1 -ExpandProperty FullName
    if (-not $Exe) { throw 'No scummvm.exe with PNG, FreeType2 and the WP-104 commits found; build one with libpng and freetype, or pass -Exe' }
}
Write-Host "Using $Exe"

# 1. Assets out of WSL (read through the \\wsl.localhost share).
$src = "\\wsl.localhost\$WslDistro" + ($AssetsDir -replace '/', '\')
if (-not (Test-Path (Join-Path $src 'tvapp.zip'))) {
    throw "tvapp.zip not found in $src (is WSL '$WslDistro' running and tvAppAssetsDir built?)"
}
New-Item -ItemType Directory -Force -Path $PreviewDir | Out-Null
foreach ($f in 'tvapp.zip', 'tvapp.ini', 'tvapp-about.txt', 'gui-icons-tvapp.dat') {
    $from = Join-Path $src $f
    if (Test-Path $from) { Copy-Item $from $PreviewDir -Force }
}

# 2. The packaged [defaults] from tvapp.ini.
$defaults = [ordered]@{}
$inDefaults = $false
foreach ($line in Get-Content (Join-Path $PreviewDir 'tvapp.ini')) {
    if ($line -match '^\s*\[(.+)\]\s*$') { $inDefaults = ($Matches[1] -eq 'defaults'); continue }
    if ($inDefaults -and $line -match '^\s*([^;#=\s][^=]*?)\s*=\s*(.*)$') { $defaults[$Matches[1]] = $Matches[2] }
}
# Android reads these from the APK; the desktop finds the theme zip on
# themepath, the icon pack on iconspath and tvapp-about.txt on extrapath.
$defaults['themepath'] = $PreviewDir
$defaults['iconspath'] = $PreviewDir
$defaults['extrapath'] = $PreviewDir
$defaults['fullscreen'] = 'false'

$ini = Join-Path $PreviewDir 'scummvm.ini'
if ($Reset -or -not (Test-Path $ini)) { Set-Content -Path $ini -Value '[scummvm]' }

# Set each key in [scummvm], replacing an existing value or appending it.
$out = [System.Collections.Generic.List[string]]::new()
$seen = @{}
$inMain = $false
$flush = {
    foreach ($k in $defaults.Keys) { if (-not $seen[$k]) { $out.Add("$k=$($defaults[$k])"); $seen[$k] = $true } }
}
foreach ($line in Get-Content $ini) {
    if ($line -match '^\s*\[(.+)\]\s*$') {
        if ($inMain) { & $flush }
        $inMain = ($Matches[1] -eq 'scummvm')
        $out.Add($line)
        continue
    }
    if ($inMain -and $line -match '^\s*([^=]+?)\s*=' -and $defaults.Contains($Matches[1])) {
        $k = $Matches[1]
        $out.Add("$k=$($defaults[$k])")
        $seen[$k] = $true
        continue
    }
    $out.Add($line)
}
if ($inMain) { & $flush }
Set-Content -Path $ini -Value $out

# 3. Launch.
$log = Join-Path $PreviewDir 'scummvm.log'
$scummArgs = @(
    "--config=$ini"
    "--logfile=$log"
    "--themepath=$PreviewDir"
    "--iconspath=$PreviewDir"
    "--extrapath=$PreviewDir"
    '--gui-theme=tvapp'
    "--window-size=$Width,$Height"
    '--debuglevel=1'
)
$proc = Start-Process -FilePath $Exe -ArgumentList $scummArgs -WorkingDirectory (Split-Path $Exe) -PassThru

Write-Host "ScummVM started (pid $($proc.Id)) with the tvapp theme at ${Width}x$Height."
Write-Host "  preview ini : $ini"
Write-Host "  log         : $log"
Write-Host "  screenshot  : Alt+S in ScummVM -> $([Environment]::GetFolderPath('MyPictures'))\ScummVM Screenshots\"
