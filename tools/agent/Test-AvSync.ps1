<#
.SYNOPSIS
Measures the recorder's audio/video offset on a known event (WP-146).

.DESCRIPTION
Starts av-sync-source.exe, an SDL2 window that once a second turns white and
starts a short tone in the same frame through SDL2 audio, the engine's own
output path (and logs that instant), records it with the agent's
own recorder (Start-TgRecording: FFmpeg gfxcapture plus app-audio-capture),
muxes the MP4 the same way a game run does, and then finds in that MP4 each
black-to-white edge (signalstats) and each tone onset (silencedetect).

Reports, per flash and averaged:
  av_offset_ms  - tone onset minus white edge in the MP4; positive means the
                  sound lands later than the picture.
  video_lag_ms  - white edge in the MP4 minus the logged flash time.
  audio_lag_ms  - tone onset in the MP4 minus the logged flash time.
The audio lag includes SDL's own output buffering (1,024 samples at 44.1 kHz,
as the engine opens it), so the engine's sound carries the same lag. The MP4 is 30 fps, so a single edge
is good to about +/-17 ms; the average over the flashes is the figure to use.

.EXAMPLE
pwsh tools/agent/Test-AvSync.ps1
#>
[CmdletBinding()]
param(
	[string]$OutputRoot = 'C:\pcloud\scooby-engine\agent-runs',
	[int]$Flashes = 12,
	[string]$AudioHelper = (Join-Path $PSScriptRoot 'bin\app-audio-capture.exe'),
	[string]$Source = (Join-Path $PSScriptRoot 'bin\av-sync-source.exe'),
	[string]$RuntimePath = 'C:\msys64\ucrt64\bin'
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'TerraGlyphAgent.psm1') -Force
foreach ($exe in $AudioHelper, $Source) { if (-not (Test-Path $exe)) { throw "no $exe; run Build-AppAudioCapture.ps1" } }
$inv = [Globalization.CultureInfo]::InvariantCulture

$run = New-TgRun -OutputRoot $OutputRoot -Mode autonomous -GameId 'avsync' -Label 'test'
Write-Host "run $($run.Id) in $($run.Dir)"

# The source: av-sync-source.exe, on SDL2 like the engine, in its own process
# so the audio helper records only it. Its flashes start 6 s in, once the
# recorder is running.
$marks = Join-Path $run.Dir 'flashes.txt'
$psi = [Diagnostics.ProcessStartInfo]::new($Source)
foreach ($a in $marks, "$Flashes", '6000') { $psi.ArgumentList.Add($a) }
$psi.UseShellExecute = $false; $psi.RedirectStandardError = $true
$psi.Environment['PATH'] = "$RuntimePath;$env:PATH"
$proc = [Diagnostics.Process]::Start($psi)
$deadline = (Get-Date).AddSeconds(20)
do { Start-Sleep -Milliseconds 200; $proc.Refresh() } while ($proc.MainWindowHandle -eq 0 -and -not $proc.HasExited -and (Get-Date) -lt $deadline)
if ($proc.MainWindowHandle -eq 0) { throw 'the sync source window never came up' }
$target = [pscustomobject]@{ Pid = $proc.Id; Hwnd = [IntPtr]$proc.MainWindowHandle }

$rec = Start-TgRecording -Run $run -Game $target -AudioHelper $AudioHelper
# Stop recording while the window is still open, then close it.
$deadline = (Get-Date).AddSeconds($Flashes + 30)
while (((Test-Path -LiteralPath $marks) ? @(Get-Content -LiteralPath $marks).Count : 0) -lt $Flashes -and -not $proc.HasExited -and (Get-Date) -lt $deadline) {
	Start-Sleep -Milliseconds 250
}
Start-Sleep -Seconds 2
Stop-TgRecording -Run $run -Recording $rec
if (-not $proc.HasExited) { $proc.CloseMainWindow() | Out-Null; if (-not $proc.WaitForExit(5000)) { $proc.Kill() } }
$proc.StandardError.ReadToEnd() | Set-Content -LiteralPath (Join-Path $run.Dir 'source.log')
$mp4 = Join-TgRecording -Recording $rec -OutFile (Join-Path $run.Dir 'avsync.mp4')

# Unix time of MP4 time 0.
$origin = $rec.T0 / 1e6 + $mp4.Cut[0]
$flashUnix = @(Get-Content -LiteralPath $marks | ForEach-Object { [double]$_ / 1e6 })

# White edges: frames whose mean luma crosses the midpoint going up.
$lines = & ffmpeg -hide_banner -i $mp4.File -vf 'signalstats,metadata=print:key=lavfi.signalstats.YAVG:file=-' -an -f null - 2>$null
$edges = [Collections.Generic.List[double]]::new(); $tPrev = $null; $yPrev = 0.0; $tCur = $null
foreach ($l in $lines) {
	if ($l -match 'pts_time:([\d.]+)') { $tCur = [double]::Parse($Matches[1], $inv) }
	elseif ($l -match 'YAVG=([\d.]+)') {
		$y = [double]::Parse($Matches[1], $inv)
		if ($null -ne $tPrev -and $yPrev -lt 128 -and $y -ge 128) { $edges.Add($tCur) }
		$tPrev = $tCur; $yPrev = $y
	}
}

# Tone onsets: the ends of the silences between tones.
$sil = (& ffmpeg -hide_banner -i $mp4.File -vn -af 'silencedetect=noise=-45dB:d=0.3' -f null - 2>&1) -join "`n"
$onsets = @([regex]::Matches($sil, 'silence_end: ([\d.]+)') | ForEach-Object { [double]::Parse($_.Groups[1].Value, $inv) })

$rows = foreach ($fu in $flashUnix) {
	$ft = $fu - $origin
	$v = $edges | Where-Object { $_ -ge $ft - 0.1 -and $_ -lt $ft + 0.6 } | Select-Object -First 1
	$a = $onsets | Where-Object { $_ -ge $ft - 0.1 -and $_ -lt $ft + 0.6 } | Select-Object -First 1
	[pscustomobject]@{
		flash_s      = [math]::Round($ft, 3)
		video_lag_ms = if ($null -ne $v) { [math]::Round(($v - $ft) * 1000) } else { $null }
		audio_lag_ms = if ($null -ne $a) { [math]::Round(($a - $ft) * 1000) } else { $null }
		av_offset_ms = if ($null -ne $v -and $null -ne $a) { [math]::Round(($a - $v) * 1000) } else { $null }
	}
}
$paired = @($rows | Where-Object { $null -ne $_.av_offset_ms })
function Get-Stat($xs) {
	if (-not $xs.Count) { return $null }
	$m = ($xs | Measure-Object -Average -Minimum -Maximum)
	[ordered]@{ mean = [math]::Round($m.Average, 1); min = $m.Minimum; max = $m.Maximum }
}
$result = [ordered]@{
	run = $run.Id; mp4 = $mp4.File; flashes = $flashUnix.Count; paired = $paired.Count
	av_offset_ms = Get-Stat @($paired.av_offset_ms); video_lag_ms = Get-Stat @($paired.video_lag_ms); audio_lag_ms = Get-Stat @($paired.audio_lag_ms)
	per_flash = $rows
}
$result | ConvertTo-Json -Depth 6 | Set-Content (Join-Path $run.Dir 'avsync.json') -Encoding utf8
Write-TgEvent $run 'avsync' @{ paired = $paired.Count; av_offset_ms = $result.av_offset_ms }
$rows | Format-Table -AutoSize | Out-String | Write-Host
"paired $($paired.Count) of $($flashUnix.Count) flashes"
"av offset (audio minus video), ms: $($result.av_offset_ms | ConvertTo-Json -Compress)"
"video lag ms: $($result.video_lag_ms | ConvertTo-Json -Compress)   audio lag ms: $($result.audio_lag_ms | ConvertTo-Json -Compress)"
"report: $(Join-Path $run.Dir 'avsync.json')"
