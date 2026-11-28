#Requires -Version 7
<#
.SYNOPSIS
    Fills a Google TV's internal storage to a chosen free-space level for one
    test step, then always removes the filler (WP-096 D4).

.DESCRIPTION
    Used by EC-014 to test the test build's storage checks with a real full
    disk. It follows the WP-096 filler safeguards:

    1. One folder only. The filler goes in /sdcard/wp096-filler/ (shared
       storage, on the same /data volume as the app's files). Nothing else is
       written, and cleanup deletes only that folder.
    2. Never a full device. The filler is sized from a fresh `df /data` so
       that -LeaveFreeMiB stays free, and that is never below 256 MiB.
    3. Automatic cleanup. A try/finally deletes the folder however the step
       ends: done, a failure, an adb error or Ctrl+C. The step starts and ends
       with `df /data`; the end must be within 1 MiB of the start.
    4. No orphans. A folder left by an earlier run is removed first.

    The filler is made with `fallocate`, in files of at most 1 GiB (one 16 GB
    fallocate fails on the TCL 65Q77K), which reserves real blocks without
    writing them (seconds, even for 15 GB, and no wear). If fallocate fails
    the script falls back to dd from /dev/zero, but only for a filler of at
    most 2 GiB; it refuses to write a bigger one to flash.

    While the filler exists the script either runs -Step, or holds until
    -ReleaseFile appears on this PC, -HoldSeconds pass, or Ctrl+C. Holding
    lets the TV be driven from other shells during the step.

.PARAMETER LeaveFreeMiB
    Free space to leave on /data while the filler exists, in MiB (256 or more).

.PARAMETER DryRunMiB
    Instead of -LeaveFreeMiB: make a filler of exactly this size (EC-014's dry
    run uses 16), hold, and clean up.

.PARAMETER Step
    A script block to run while the filler exists. It gets one argument, a
    hashtable with StartAvailKiB, FillerBytes and AdbArgs.

.PARAMETER ReleaseFile
    A path on this PC. With no -Step, the script holds until this file exists.

.PARAMETER HoldSeconds
    The longest the filler is held with no -Step (default 1800).

.PARAMETER Transport
    adb transport id (`adb devices -l`), for a TV listed twice.

.PARAMETER Serial
    adb serial, instead of -Transport.

.EXAMPLE
    # EC-014 dry run: a 16 MiB filler, then press Ctrl+C.
    ./tools/Invoke-TvFiller.ps1 -DryRunMiB 16 -Transport 4

.EXAMPLE
    # Leave 600 MiB free until C:\temp\release exists.
    ./tools/Invoke-TvFiller.ps1 -LeaveFreeMiB 600 -ReleaseFile C:\temp\release -Transport 4
#>
[CmdletBinding(DefaultParameterSetName = 'Leave')]
param(
    [Parameter(Mandatory, ParameterSetName = 'Leave')]
    [ValidateRange(256, [long]::MaxValue)]
    [long] $LeaveFreeMiB,

    [Parameter(Mandatory, ParameterSetName = 'DryRun')]
    [ValidateRange(1, 64)]
    [int] $DryRunMiB,

    [scriptblock] $Step,
    [string] $ReleaseFile,
    [int] $HoldSeconds = 1800,
    [string] $Transport,
    [string] $Serial
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$Folder = '/sdcard/wp096-filler'
$FloorBytes = 256MB
$MaxFallbackBytes = 2GB
$ChunkBytes = 1GB
$DriftLimitKiB = 1024

$adbArgs = @()
if ($Transport) { $adbArgs = @('-t', $Transport) }
elseif ($Serial) { $adbArgs = @('-s', $Serial) }

function Invoke-TvShell([string] $Command) {
    $out = & adb @adbArgs shell $Command 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "adb shell '$Command' failed ($LASTEXITCODE): $out"
    }
    return $out
}

# Available KiB on /data, as `df -k /data` reports it for an app.
function Get-AvailKiB {
    $lines = @(Invoke-TvShell 'df -k /data') | Where-Object { $_ -match '\S' }
    $fields = ($lines[-1] -split '\s+')
    return [long] $fields[3]
}

function Write-Df([string] $Label) {
    $kib = Get-AvailKiB
    Write-Host ("[filler] df /data {0}: {1:N0} KiB available ({2:N1} MiB)" -f $Label, $kib, ($kib / 1024))
    return $kib
}

# Safeguard 4: remove anything left from an earlier run, before anything else.
$left = Invoke-TvShell "if [ -e $Folder ]; then echo present; else echo absent; fi"
if ("$left".Trim() -eq 'present') {
    Write-Host "[filler] Removing $Folder left from an earlier run"
    Invoke-TvShell "rm -rf $Folder" | Out-Null
}

$startKiB = Write-Df 'at start'
$startBytes = $startKiB * 1KB
if ($PSCmdlet.ParameterSetName -eq 'DryRun') {
    $fillerBytes = [long] $DryRunMiB * 1MB
}
else {
    $fillerBytes = $startBytes - ($LeaveFreeMiB * 1MB)
}
# Safeguard 2: never below the floor, whatever was asked.
if ($startBytes - $fillerBytes -lt $FloorBytes) {
    throw ("[filler] Refused: a {0:N0}-byte filler would leave {1:N0} bytes free, under the 256 MiB floor" -f $fillerBytes, ($startBytes - $fillerBytes))
}
if ($fillerBytes -le 0) {
    throw ("[filler] Refused: only {0:N1} MiB is free; nothing to fill to leave {1} MiB" -f ($startBytes / 1MB), $LeaveFreeMiB)
}

$result = 'not run'
try {
    Invoke-TvShell "mkdir -p $Folder" | Out-Null
    # One fallocate per 1 GiB chunk: on the TCL 65Q77K (32-bit Toybox over
    # FUSE) a single fallocate of 16 GB fails with "Invalid argument".
    $made = 'FALLOCATE_OK'
    $remaining = $fillerBytes
    $chunk = 0
    while ($remaining -gt 0) {
        $len = [math]::Min($remaining, $ChunkBytes)
        $name = '{0}/filler-{1:D3}.bin' -f $Folder, $chunk
        $out = & adb @adbArgs shell "fallocate -l $len $name && echo FALLOCATE_OK" 2>&1
        if ("$out" -notmatch 'FALLOCATE_OK') {
            $made = "$out"
            Invoke-TvShell "rm -f $Folder/filler-*.bin" | Out-Null
            break
        }
        $remaining -= $len
        $chunk++
    }
    if ($made -ne 'FALLOCATE_OK') {
        Write-Host "[filler] fallocate failed: $made"
        if ($fillerBytes -gt $MaxFallbackBytes) {
            throw ("[filler] Refused: the dd fallback won't write {0:N0} bytes (over 2 GiB) to flash" -f $fillerBytes)
        }
        $mib = [math]::Ceiling($fillerBytes / 1MB)
        Write-Host "[filler] Falling back to dd: $mib MiB of zeros"
        Invoke-TvShell "dd if=/dev/zero of=$Folder/filler-dd.bin bs=1048576 count=$mib" | Out-Null
    }
    $fillKiB = Write-Df 'with the filler'
    Write-Host ("[filler] Filler: {0:N0} bytes requested in {1} file(s); free space fell by {2:N0} KiB" -f $fillerBytes, [math]::Max($chunk, 1), ($startKiB - $fillKiB))
    if ($fillKiB * 1KB -lt $FloorBytes) {
        throw '[filler] Free space is under the 256 MiB floor; removing the filler now'
    }

    if ($Step) {
        & $Step @{ StartAvailKiB = $startKiB; FillerBytes = $fillerBytes; AdbArgs = $adbArgs }
    }
    else {
        $until = (Get-Date).AddSeconds($HoldSeconds)
        $why = if ($ReleaseFile) { "until $ReleaseFile exists, " } else { '' }
        Write-Host "[filler] Holding ${why}for at most $HoldSeconds s, or until Ctrl+C"
        while ((Get-Date) -lt $until) {
            if ($ReleaseFile -and (Test-Path -LiteralPath $ReleaseFile)) {
                Write-Host '[filler] Release file found'
                break
            }
            Start-Sleep -Seconds 1
        }
    }
    $result = 'step finished'
}
catch {
    $result = "step failed: $_"
    throw
}
finally {
    # Safeguard 3: runs on a pass, a failure, an adb error and Ctrl+C.
    if ($result -eq 'not run') { $result = 'interrupted (Ctrl+C or a stop)' }
    Write-Host "[filler] Cleanup ($result): removing $Folder"
    & adb @adbArgs shell "rm -rf $Folder" 2>&1 | Out-Null
    $gone = & adb @adbArgs shell "if [ -e $Folder ]; then echo present; else echo absent; fi" 2>&1
    Write-Host "[filler] $Folder after cleanup: $("$gone".Trim())"
    $endKiB = Write-Df 'at end'
    $drift = $endKiB - $startKiB
    if ([math]::Abs($drift) -le $DriftLimitKiB) {
        Write-Host ("[filler] PASS: df /data at end is within 1 MiB of the start ({0:+#;-#;0} KiB)" -f $drift)
    }
    else {
        Write-Host ("[filler] FAIL: df /data at end differs from the start by {0:+#;-#;0} KiB (limit 1024)" -f $drift)
        if ($drift -gt 0) {
            # Seen on the TCL in EC-014 Step 3: near-full storage makes Android
            # free other apps' caches, so more is free at the end. A filler or
            # staging leak shows as less free space instead.
            Write-Host '[filler] Free space went up, not down: Android likely freed cache while storage was low. Check that nothing was left behind.'
        }
        $global:LASTEXITCODE = 2
    }
}
