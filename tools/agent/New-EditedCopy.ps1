<#
.SYNOPSIS
WP-146: the edited copy of a run's video, with the model's thinking pauses shortened.

.DESCRIPTION
Reads a run folder (run.jsonl, the engine logs, gameplay.json from
Join-TgSegments) and writes gameplay-edited.mp4 and edited.json next to
gameplay.mp4, which is left as it is.

Only the time the game sat waiting for the model is shortened: from a step's
result (or the game being ready) to the next decision. Each such pause keeps
-KeepSeconds at both ends, and nothing is cut while a voice line, a scene or a
movie plays (from the engine log, widened by a second either side for its
one-second timestamps). Pieces shorter than -MinCutSeconds stay. Nothing is
added, and no action is removed or reordered: the script checks that no action
falls inside a cut and stops if one does. edited.json lists every cut, in wall
clock and in gameplay.mp4's time.

.EXAMPLE
pwsh tools/agent/New-EditedCopy.ps1 -RunDir C:\pcloud\scooby-engine\agent-runs\<run>
#>
[CmdletBinding()]
param(
	[Parameter(Mandatory)][string]$RunDir,
	[double]$KeepSeconds = 0.75,
	[double]$MinCutSeconds = 1.0,
	[int]$ChunkRanges = 30
)
$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture
function ConvertTo-Us([DateTimeOffset]$t) { [int64](($t.UtcTicks - 621355968000000000L) / 10) }

$full = Join-Path $RunDir 'gameplay.mp4'
$joined = Get-Content -Raw -LiteralPath (Join-Path $RunDir 'gameplay.json') | ConvertFrom-Json
$events = @(Get-Content -LiteralPath (Join-Path $RunDir 'run.jsonl') | ForEach-Object { $_ | ConvertFrom-Json -DateKind String })
foreach ($e in $events) { $e | Add-Member -NotePropertyName us -NotePropertyValue (ConvertTo-Us ([DateTimeOffset]::Parse($e.t, $inv))) }

# What must not be cut: voice lines, scenes and movies, from every engine log
# of the run (local time, one-second resolution).
$protect = [Collections.Generic.List[object]]::new()
foreach ($log in Get-ChildItem -LiteralPath $RunDir -Filter 'engine*.log') {
	$open = @{}
	foreach ($l in Get-Content -LiteralPath $log.FullName) {
		$m = [regex]::Match($l, '^\[(\d{4}-\d\d-\d\d \d\d:\d\d:\d\d)\] (.*)$')
		if (-not $m.Success) { continue }
		$us = ConvertTo-Us ([DateTimeOffset][datetime]::ParseExact($m.Groups[1].Value, 'yyyy-MM-dd HH:mm:ss', $inv))
		$text = $m.Groups[2].Value
		$startKey = $null; $endKey = $null
		if ($text -match '^play (\S+) from Voice\.dat:') { $startKey = "voice $($Matches[1])" }
		elseif ($text -match '^sound (\S+) ended') { $endKey = "voice $($Matches[1])" }
		elseif ($text -match '^scene (\S+) starts') { $startKey = "scene $($Matches[1])" }
		elseif ($text -match '^scene (\S+) over') { $endKey = "scene $($Matches[1])" }
		elseif ($text -match '^Playing movie \((\d+)\)') { $startKey = "movie $($Matches[1])" }
		elseif ($text -match '^movie \((\d+)\) ended') { $endKey = "movie $($Matches[1])" }
		if ($startKey) { $open[$startKey] = $us }
		if ($endKey -and $open.ContainsKey($endKey)) { $protect.Add([int64[]]@(($open[$endKey] - 1000000), ($us + 2000000))); $open.Remove($endKey) }
	}
	# Started and never seen to end: protect a generous minute.
	foreach ($k in $open.Keys) { $protect.Add([int64[]]@(($open[$k] - 1000000), ($open[$k] + 60000000))) }
}

# The pauses: from a result (or ready) to the next decision, broken by
# anything else that happens to the game or the recording in between.
$pauses = [Collections.Generic.List[object]]::new()
$from = $null
foreach ($e in ($events | Sort-Object us)) {
	switch ($e.type) {
		{ $_ -in 'result', 'ready' } { $from = $e.us }
		'decision' { if ($null -ne $from) { $pauses.Add(@($from, $e.us)) }; $from = $null }
		{ $_ -in 'action', 'game_stopped', 'segment_rotate', 'recording_start', 'recording_stop' } { $from = $null }
	}
}

# Cut the middle of each pause, minus protected time.
$keepUs = [int64]($KeepSeconds * 1e6); $minUs = [int64]($MinCutSeconds * 1e6)
$cuts = [Collections.Generic.List[object]]::new()
foreach ($p in $pauses) {
	$pieces = [Collections.Generic.List[object]]::new()
	$pieces.Add([int64[]]@(($p[0] + $keepUs), ($p[1] - $keepUs)))
	foreach ($g in $protect) {
		$next = [Collections.Generic.List[object]]::new()
		foreach ($c in $pieces) {
			if ($g[1] -le $c[0] -or $g[0] -ge $c[1]) { $next.Add($c); continue }
			if ($g[0] -gt $c[0]) { $next.Add([int64[]]@($c[0], $g[0])) }
			if ($g[1] -lt $c[1]) { $next.Add([int64[]]@($g[1], $c[1])) }
		}
		$pieces = $next
	}
	foreach ($c in $pieces) { if ($c[1] - $c[0] -ge $minUs) { $cuts.Add($c) } }
}
foreach ($a in ($events | Where-Object type -eq 'action')) {
	if ($cuts | Where-Object { $a.us -ge $_[0] -and $a.us -le $_[1] }) { throw "step $($a.step)'s action falls inside a cut; not making the edited copy" }
}

# Wall clock to gameplay.mp4 time, segment by segment.
$duration = [double](& ffprobe -v error -show_entries format=duration -of csv=p=0 $full)
$videoCuts = [Collections.Generic.List[object]]::new()
foreach ($c in $cuts) {
	foreach ($sp in $joined.Segments) {
		$s0 = [int64]$sp.StartUs; $s1 = $s0 + [int64]([double]$sp.KeepS * 1e6)
		$a = [math]::Max($c[0], $s0); $b = [math]::Min($c[1], $s1)
		if ($b -le $a) { continue }
		$va = [double]$sp.OffsetS + ($a - $s0) / 1e6; $vb = [double]$sp.OffsetS + ($b - $s0) / 1e6
		$videoCuts.Add([pscustomobject]@{ wall_start_us = $a; wall_end_us = $b; video_start = [math]::Round($va, 3); video_end = [math]::Round([math]::Min($vb, $duration), 3) })
	}
}
$videoCuts = @($videoCuts | Sort-Object video_start)

$keep = [Collections.Generic.List[object]]::new()
$at = 0.0
foreach ($c in $videoCuts) { if ($c.video_start -gt $at) { $keep.Add(@($at, $c.video_start)) }; $at = [math]::Max($at, $c.video_end) }
if ($at -lt $duration) { $keep.Add(@($at, $duration)) }
# ffmpeg's expression parser can't take hundreds of ranges in one select,
# so the kept ranges go through in chunks of -ChunkRanges: each chunk is cut
# from its own window of gameplay.mp4, and the chunks are joined (decoded and
# encoded once more, so their audio joins without gaps).
$out = Join-Path $RunDir 'gameplay-edited.mp4'
$tmp = Join-Path $RunDir 'edited-chunks'
Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
$chunks = [Collections.Generic.List[string]]::new()
for ($c = 0; $c -lt $keep.Count; $c += $ChunkRanges) {
	$group = @($keep[$c..([math]::Min($c + $ChunkRanges, $keep.Count) - 1)])
	$w0 = $group[0][0]; $w1 = $group[-1][1]
	$expr = ($group | ForEach-Object { 'between(t,{0},{1})' -f ($_[0] - $w0).ToString('0.000', $inv), ($_[1] - $w0).ToString('0.000', $inv) }) -join '+'
	$fs = Join-Path $tmp ('chunk-{0:d3}.filter.txt' -f $chunks.Count)
	"[0:v]select='$expr',setpts=N/FRAME_RATE/TB[v];[0:a]aselect='$expr',asetpts=N/SR/TB[a]" | Set-Content -LiteralPath $fs -Encoding ascii -NoNewline
	$part = Join-Path $tmp ('chunk-{0:d3}.mkv' -f $chunks.Count)
	& ffmpeg -hide_banner -loglevel error -y -ss $w0.ToString('0.000', $inv) -to $w1.ToString('0.000', $inv) -i $full -/filter_complex $fs `
		-map '[v]' -map '[a]' -c:v libx264 -preset veryfast -crf 12 -c:a pcm_s16le $part
	if ($LASTEXITCODE -ne 0) { throw "the edited copy failed on chunk $($chunks.Count) ($LASTEXITCODE)" }
	$chunks.Add($part)
}
if ($chunks.Count -eq 1) {
	& ffmpeg -hide_banner -loglevel error -y -i $chunks[0] -c:v libx264 -preset medium -crf 18 -c:a aac -b:a 192k -movflags +faststart $out
} else {
	$argv = @('-hide_banner', '-loglevel', 'error', '-y')
	foreach ($p in $chunks) { $argv += '-i', $p }
	$graph = ((0..($chunks.Count - 1) | ForEach-Object { "[${_}:v][${_}:a]" }) -join '') + "concat=n=$($chunks.Count):v=1:a=1[v][a]"
	$argv += '-filter_complex', $graph, '-map', '[v]', '-map', '[a]', '-c:v', 'libx264', '-preset', 'medium', '-crf', '18', '-c:a', 'aac', '-b:a', '192k', '-movflags', '+faststart', $out
	& ffmpeg @argv
}
if ($LASTEXITCODE -ne 0) { throw "the edited copy failed joining its chunks ($LASTEXITCODE)" }
Remove-Item -LiteralPath $tmp -Recurse -Force

$edited = [double](& ffprobe -v error -show_entries format=duration -of csv=p=0 $out)
$removed = ($videoCuts | Measure-Object -Sum { $_.video_end - $_.video_start }).Sum
$summary = [ordered]@{
	file = $out; source = $full; original_s = [math]::Round($duration, 2); edited_s = [math]::Round($edited, 2)
	removed_s = [math]::Round([double]$removed, 2); cuts = $videoCuts.Count; pauses = $pauses.Count
	rules = "thinking pauses only (result or ready to the next decision), $KeepSeconds s kept at each end, no cut during a voice line, scene or movie, pieces under $MinCutSeconds s kept"
}
[ordered]@{ summary = $summary; cuts = $videoCuts } | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $RunDir 'edited.json') -Encoding utf8
[pscustomobject]$summary
