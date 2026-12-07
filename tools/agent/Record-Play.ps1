<#
.SYNOPSIS
WP-146: records a person playing a TerraGlyph game, with the game's own audio
and a chapter at each room.

.DESCRIPTION
No agent and no model: you play, the tools only record. The engine starts the
same way the agent's runs start (Start-TgGame: a config and saves folder of the
recording's own, the input and script channels logged), and the window's video
and the game's audio are recorded the same way (Start-TgRecording). Play as
usual; when you close the game window, or the game exits after the credits,
the recording is joined into gameplay.mp4 (Join-RunRecording.ps1).

The chapters come from the engine log, whose lines carry the time: each
"room ROOM_x: opening" line starts a chapter named after the room (ROOM_P12_Saloon
gives "Saloon"), and the credits line starts "Credits". A room left again in
under -MinChapterSeconds (10, YouTube's shortest chapter) was passed through:
the chapter before runs on over it, and two chapters in a row in the same room
become one. The first chapter starts at 0:00. They go to

  chapters.txt   one "m:ss Title" line per chapter, for a YouTube description
  chapters.json  each chapter's exact start in seconds and its room
  gameplay.mp4   as MP4 chapter markers (players such as VLC and MPC show them)

To rename a chapter, edit chapters.txt and run -ChaptersFor on the folder: it
writes chapters.txt as it stands into gameplay.mp4. Delete chapters.txt first to
build it again from the engine log.

Everything lands in a folder under -OutputRoot: run.jsonl (every line has
"mode":"human"), engine.log, the masters in recording\seg-001\, gameplay.mp4,
the chapters and report.json. The recording is labelled as a person's play in
run.jsonl and report.json; nothing in it is the agent's.

The window opens at -WindowScale times the game's size (2: 1280x960), and the
video is that size. Don't resize the window or switch to full screen while
recording: the video can't change size partway. The recording is one piece from start to
finish; to stop and go on another day, start the next session with
-ContinueFrom <this folder>: its saves are copied in and you pick up from your
save in the game. Nothing is uploaded.

.EXAMPLE
pwsh tools/agent/Record-Play.ps1

.EXAMPLE
pwsh tools/agent/Record-Play.ps1 -ContinueFrom C:\pcloud\scooby-engine\play-recordings\<folder>

.EXAMPLE
pwsh tools/agent/Record-Play.ps1 -ChaptersFor C:\pcloud\scooby-engine\play-recordings\<folder>
#>
[CmdletBinding(DefaultParameterSetName = 'Play')]
param(
	[Parameter(ParameterSetName = 'Play')][string]$GamePath = 'C:\pcloud\scooby-engine\wp-085-showdown-copy\scooby',
	[Parameter(ParameterSetName = 'Play')][string]$Game = 'showdown',
	# The engine the agent's runs use (pinned for WP-146).
	[Parameter(ParameterSetName = 'Play')][string]$ScummvmExe = (Join-Path $env:LOCALAPPDATA 'terraglyph-agent\engine-m2\scummvm.exe'),
	[Parameter(ParameterSetName = 'Play')][string]$OutputRoot = 'C:\pcloud\scooby-engine\play-recordings',
	# Who played, for run.jsonl and report.json.
	[Parameter(ParameterSetName = 'Play')][string]$Player,
	[Parameter(ParameterSetName = 'Play')][string]$Label = 'play',
	# A previous recording's folder: its saves are copied into this one's.
	[Parameter(ParameterSetName = 'Play')][string]$ContinueFrom,
	# The window, and so the video, as a multiple of the game's size: 2 gives
	# 1280x960 for a 640x480 game, each game pixel an even 2x2 block; 1.5 is
	# what the engine picks by itself on a 1920-wide screen.
	[Parameter(ParameterSetName = 'Play')][ValidateSet('1', '1.5', '2')][string]$WindowScale = '2',
	[Parameter(ParameterSetName = 'Play')][string]$AudioHelper = (Join-Path $PSScriptRoot 'bin\app-audio-capture.exe'),
	# A finished recording's folder: write its chapters into gameplay.mp4 again.
	[Parameter(Mandatory, ParameterSetName = 'Chapters')][string]$ChaptersFor,
	[int]$MinChapterSeconds = 10
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Import-Module (Join-Path $PSScriptRoot 'TerraGlyphAgent.psm1') -Force
$inv = [Globalization.CultureInfo]::InvariantCulture

# --- Chapters ----------------------------------------------------------------

function ConvertTo-ChapterTitle([string]$Room) {
	# ROOM_P10_Front_Of_General_Store -> Front of General Store; ROOM_P04_Street2 -> Street 2
	$t = ($Room -replace '^ROOM_', '' -replace '^P\d+_', '' -replace '_', ' ') -creplace '(?<=[A-Za-z])(?=\d)', ' '
	$words = @($t -split ' ' | Where-Object { $_ })
	for ($i = 1; $i -lt $words.Count; $i++) { if ($words[$i] -in 'of', 'the', 'and', 'to', 'at') { $words[$i] = $words[$i].ToLowerInvariant() } }
	$words -join ' '
}

function Get-RoomMarks([string]$Dir) {
	<# Each room opening and the credits in the engine logs, as wall-clock microseconds. #>
	$logs = @(Get-ChildItem -LiteralPath $Dir -Filter 'engine*.log' | Sort-Object { if ($_.BaseName -match '-(\d+)$') { [int]$Matches[1] } else { 1 } })
	foreach ($f in $logs) {
		foreach ($l in [IO.File]::ReadLines($f.FullName)) {
			$m = [regex]::Match($l, '^\[(?<t>\d{4}-\d\d-\d\d \d\d:\d\d:\d\d)\] (?:room (?<room>ROOM_\S+): opening|credits: the game is over)')
			if (-not $m.Success) { continue }
			# The log's time is local and to the second.
			$local = [DateTime]::ParseExact($m.Groups['t'].Value, 'yyyy-MM-dd HH:mm:ss', $inv, [Globalization.DateTimeStyles]::AssumeLocal)
			$room = if ($m.Groups['room'].Success) { $m.Groups['room'].Value } else { 'credits' }
			[pscustomobject]@{
				Us    = [DateTimeOffset]::new($local).ToUnixTimeMilliseconds() * 1000L
				Room  = $room
				Title = if ($room -eq 'credits') { 'Credits' } else { ConvertTo-ChapterTitle $room }
			}
		}
	}
}

function ConvertTo-VideoSeconds([int64]$Us, $Segments) {
	<# A wall-clock time's place in gameplay.mp4 (Join-TgSegments' spans); $null after its end. #>
	foreach ($s in @($Segments | Sort-Object OffsetS)) {
		if ($Us -lt $s.StartUs) { return [double]$s.OffsetS }   # before the recording, or in a gap between segments
		if ($Us -lt $s.StartUs + [int64]($s.KeepS * 1e6)) { return [double]$s.OffsetS + ($Us - $s.StartUs) / 1e6 }
	}
	$null
}

function Get-Chapters($Marks, [double]$Length, [int]$MinSeconds) {
	$m = @($Marks | Where-Object { $null -ne $_.T -and $_.T -lt $Length } | Sort-Object T)
	if (-not $m.Count) { return @([pscustomobject]@{ T = 0.0; Title = 'Gameplay'; Room = '' }) }
	# A room left again within MinSeconds was passed through: the chapter before runs on over it.
	$kept = [Collections.Generic.List[object]]::new()
	for ($i = 0; $i -lt $m.Count; $i++) {
		$next = if ($i + 1 -lt $m.Count) { $m[$i + 1].T } else { $Length }
		if ($next - $m[$i].T -ge $MinSeconds) { $kept.Add($m[$i]) }
	}
	if (-not $kept.Count) { $kept.Add($m[0]) }
	# The same room twice in a row is one chapter.
	$out = [Collections.Generic.List[object]]::new()
	foreach ($k in $kept) { if (-not $out.Count -or $out[$out.Count - 1].Title -ne $k.Title) { $out.Add([pscustomobject]@{ T = [double]$k.T; Title = $k.Title; Room = $k.Room }) } }
	$out[0].T = 0.0
	$out.ToArray()
}

function Format-ChapterTime([double]$Seconds) {
	$s = [int][math]::Floor($Seconds); $h = [math]::Floor($s / 3600); $mm = [math]::Floor(($s % 3600) / 60); $ss = $s % 60
	if ($h -gt 0) { '{0}:{1:00}:{2:00}' -f $h, $mm, $ss } else { '{0}:{1:00}' -f $mm, $ss }
}

function Read-ChaptersText([string]$Path) {
	foreach ($l in Get-Content -LiteralPath $Path) {
		$m = [regex]::Match($l, '^\s*(?:(?<h>\d+):)?(?<m>\d+):(?<s>\d\d)\s+(?<title>\S.*?)\s*$')
		if ($m.Success) {
			$h = if ($m.Groups['h'].Success) { [int]$m.Groups['h'].Value } else { 0 }
			[pscustomobject]@{ T = [double]($h * 3600 + [int]$m.Groups['m'].Value * 60 + [int]$m.Groups['s'].Value); Title = $m.Groups['title'].Value }
		}
	}
}

function Set-Mp4Chapters([string]$Mp4, $Chapters, [double]$Length) {
	<# Writes the chapters into the MP4 as chapter markers; the streams are copied, not re-encoded. #>
	$c = @($Chapters | Sort-Object T)
	$sb = [Text.StringBuilder]::new(";FFMETADATA1`n")
	for ($i = 0; $i -lt $c.Count; $i++) {
		$end = if ($i + 1 -lt $c.Count) { $c[$i + 1].T } else { $Length }
		$title = $c[$i].Title -replace '([=;#\\])', '\$1'
		[void]$sb.Append("[CHAPTER]`nTIMEBASE=1/1000`nSTART=$([int64]($c[$i].T * 1000))`nEND=$([int64]($end * 1000))`ntitle=$title`n")
	}
	$meta = "$Mp4.ffmeta.txt"; $tmp = "$Mp4.tmp.mp4"
	[IO.File]::WriteAllText($meta, $sb.ToString(), [Text.UTF8Encoding]::new($false))
	try {
		& ffmpeg -hide_banner -loglevel error -y -i $Mp4 -f ffmetadata -i $meta -map 0 -map_metadata 0 -map_chapters 1 -c copy -movflags +faststart $tmp
		if ($LASTEXITCODE -ne 0) { throw "writing the chapters failed ($LASTEXITCODE)" }
		Move-Item -LiteralPath $tmp -Destination $Mp4 -Force
	} finally {
		Remove-Item -LiteralPath $meta, $tmp -ErrorAction SilentlyContinue
	}
}

function Update-Chapters([string]$Dir, [int]$MinSeconds) {
	<# chapters.txt (built from the engine log if it isn't there) into gameplay.mp4. #>
	$mp4 = Join-Path $Dir 'gameplay.mp4'
	if (-not (Test-Path -LiteralPath $mp4)) { throw "no gameplay.mp4 in $Dir" }
	$length = [double](& ffprobe -v error -show_entries format=duration -of csv=p=0 $mp4)
	$txt = Join-Path $Dir 'chapters.txt'
	$built = $false
	if (Test-Path -LiteralPath $txt) {
		$chapters = @(Read-ChaptersText $txt)
		if (-not $chapters.Count) { throw "no 'm:ss Title' lines in $txt" }
	} else {
		$segments = (Get-Content -Raw -LiteralPath (Join-Path $Dir 'gameplay.json') | ConvertFrom-Json).Segments
		$marks = foreach ($k in @(Get-RoomMarks $Dir)) {
			[pscustomobject]@{ T = (ConvertTo-VideoSeconds $k.Us $segments); Title = $k.Title; Room = $k.Room }
		}
		$chapters = @(Get-Chapters $marks $length $MinSeconds)
		[IO.File]::WriteAllLines($txt, [string[]]@($chapters | ForEach-Object { '{0} {1}' -f (Format-ChapterTime $_.T), $_.Title }), [Text.UTF8Encoding]::new($false))
		$chapters | Select-Object @{ n = 'start_s'; e = { [math]::Round($_.T, 3) } }, @{ n = 'title'; e = { $_.Title } }, @{ n = 'room'; e = { $_.Room } } |
			ConvertTo-Json -AsArray | Set-Content -LiteralPath (Join-Path $Dir 'chapters.json') -Encoding utf8
		$built = $true
	}
	Set-Mp4Chapters $mp4 $chapters $length
	[pscustomobject]@{ Count = $chapters.Count; Built = $built; File = $txt; LengthSeconds = $length; Chapters = $chapters }
}

if ($PSCmdlet.ParameterSetName -eq 'Chapters') {
	return Update-Chapters $ChaptersFor $MinChapterSeconds
}

# --- Play and record ---------------------------------------------------------

foreach ($p in $ScummvmExe, $AudioHelper, $GamePath) { if (-not (Test-Path -LiteralPath $p)) { throw "not found: $p" } }
$savesFrom = $null
if ($ContinueFrom) {
	$savesFrom = Join-Path $ContinueFrom 'saves'
	if (-not (Test-Path -LiteralPath $savesFrom)) { throw "no saves folder in $ContinueFrom" }
}
$profileData = Import-PowerShellDataFile (Join-Path $PSScriptRoot "games\$Game.psd1")
New-Item -ItemType Directory -Force -Path $OutputRoot | Out-Null
$run = New-TgRun -OutputRoot $OutputRoot -Mode human -GameId $profileData.Id -Label $Label
foreach ($unused in 'frames', 'decisions') { Remove-Item -LiteralPath (Join-Path $run.Dir $unused) -ErrorAction SilentlyContinue }
Write-TgEvent $run 'player' @{ player = $Player; note = 'a person plays; the tools only record (no agent, no model)'; continue_from = $ContinueFrom }

# ($engine, not $game: names ignore case, and -Game is a [string].)
$scale = [double]::Parse($WindowScale, $inv)
$windowSize = @([int]($profileData.Width * $scale), [int]($profileData.Height * $scale))
$engine = Start-TgGame -Run $run -GameProfile $profileData -GamePath $GamePath -ScummvmExe $ScummvmExe -SavesFrom $savesFrom -WindowSize $windowSize
$rec = $null; $started = Get-Date; $rooms = [Collections.Generic.List[string]]::new(); $finished = $false
try {
	$rec = Start-TgRecording -Run $run -Game $engine -AudioHelper $AudioHelper -Segment 1
	Write-Host "Recording in $($run.Dir)"
	Write-Host 'Play the game. Close its window (or quit in the game) when you are done; leave the window size as it is.'
	while (Test-TgGameAlive $engine) {
		foreach ($e in (Read-TgEngineLog $engine).Events) {
			if ($e.kind -eq 'room') {
				$rooms.Add($e.room)
				Write-Host ('{0}  {1}' -f (Format-ChapterTime ((Get-Date) - $started).TotalSeconds), (ConvertTo-ChapterTitle $e.room))
			} elseif ($e.kind -eq 'finished') {
				$finished = $true
				Write-TgEvent $run 'game_finished' @{ player = $e.player }
				Write-Host ('{0}  Credits' -f (Format-ChapterTime ((Get-Date) - $started).TotalSeconds))
			}
		}
		Start-Sleep -Milliseconds 500
	}
} finally {
	# A failure here must not hide the one that brought us here.
	if ($rec) { try { Stop-TgRecording -Run $run -Recording $rec } catch { Write-Warning "stopping the recording: $_" } }
	try { Stop-TgGame -Run $run -Game $engine } catch { Write-Warning "stopping the game: $_" }
}
$ended = Get-Date
Write-Host 'Joining the recording...'
$join = & (Join-Path $PSScriptRoot 'Join-RunRecording.ps1') -RunDir $run.Dir -NoEditedCopy
$chapters = Update-Chapters $run.Dir $MinChapterSeconds
$media = Test-TgMedia (Join-Path $run.Dir 'gameplay.mp4')
$report = [ordered]@{
	run               = $run.Id
	mode              = 'human'
	note              = 'A person played; the tools only recorded. No agent and no model took part.'
	player            = $Player
	game              = $profileData.Title
	started           = $started.ToString('o')
	ended             = $ended.ToString('o')
	play_minutes      = [math]::Round(($ended - $started).TotalMinutes, 1)
	finished          = $finished
	room_changes      = $rooms.Count
	rooms             = @($rooms | Select-Object -Unique).Count
	video             = 'gameplay.mp4'
	video_seconds     = [math]::Round($media.DurationSeconds, 2)
	video_size        = '{0}x{1}' -f @($media.Streams | Where-Object codec_type -eq 'video')[0].width, @($media.Streams | Where-Object codec_type -eq 'video')[0].height
	window_scale      = $scale
	has_video         = $media.HasVideo
	has_audio         = $media.HasAudio
	audio_mean_db     = $media.AudioMeanDb
	chapters          = $chapters.Count
	unusable_segments = $join.Unusable
}
$report | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $run.Dir 'report.json') -Encoding utf8
Write-TgEvent $run 'run_end' @{ finished = $finished; video_seconds = $report.video_seconds; chapters = $chapters.Count }
Write-Host ("Done: {0} ({1} min, {2} chapters{3})" -f (Join-Path $run.Dir 'gameplay.mp4'), [math]::Round($media.DurationSeconds / 60, 1), $chapters.Count, $(if ($finished) { ', to the credits' } else { '' }))
[pscustomobject]$report
