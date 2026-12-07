<#
.SYNOPSIS
WP-146: copies of a run's video with a pointer and a mark on every click.

.DESCRIPTION
The agent posts its clicks to the game window without moving a pointer, and
the game's own cursor sits parked at the window's edge, so a viewer of the
recording can't see where the agent clicked. This draws it in afterwards: a
pointer that glides to each click's target in the moments before the click
and rests there, and a ring where the click lands. Drags glide from start to
end. Waits and keys leave the pointer where it is.

The clicks and their times come from run.jsonl (the action events, logged as
each action is sent); gameplay.json maps them onto gameplay.mp4, and
edited.json onto gameplay-edited.mp4. The pointer and ring are drawn here, not
taken from the game. Each source gets a -marked.mp4 copy beside it; the
sources are left as they are, and the audio is copied unchanged.

.EXAMPLE
pwsh tools/agent/Add-ClickMarks.ps1 -RunDir C:\pcloud\scooby-engine\agent-runs\<run>
#>
[CmdletBinding()]
param(
	[Parameter(Mandatory)][string]$RunDir,
	# Which videos to mark (file names in the run folder); those missing are skipped.
	[string[]]$Sources = @('gameplay.mp4', 'gameplay-edited.mp4'),
	[double]$GlideSeconds = 0.5,
	[double]$RingSeconds = 0.35,
	[int]$GameWidth = 640,
	[int]$GameHeight = 480
)
$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture
function ConvertTo-Us([DateTimeOffset]$t) { [int64](($t.UtcTicks - 621355968000000000L) / 10) }
function F([double]$v) { $v.ToString('0.000', $inv) }

$joined = Get-Content -Raw -LiteralPath (Join-Path $RunDir 'gameplay.json') | ConvertFrom-Json
$actions = @(Get-Content -LiteralPath (Join-Path $RunDir 'run.jsonl') | Where-Object { $_ -match '"type":"action"' } | ForEach-Object { $_ | ConvertFrom-Json -DateKind String } |
	Where-Object { $_.action -in 'click', 'drag' })

# Wall clock to gameplay.mp4 time, as New-EditedCopy.ps1 does it.
function Get-FullTime([int64]$us) {
	foreach ($sp in $joined.Segments) {
		$s0 = [int64]$sp.StartUs; $s1 = $s0 + [int64]([double]$sp.KeepS * 1e6)
		if ($us -ge $s0 -and $us -le $s1) { return [double]$sp.OffsetS + ($us - $s0) / 1e6 }
	}
	$null                                                    # in a seam or after the end
}
$moves = foreach ($a in $actions) {
	$t = Get-FullTime (ConvertTo-Us ([DateTimeOffset]::Parse($a.t, $inv)))
	if ($null -eq $t) { continue }
	[pscustomobject]@{ t = $t; action = $a.action; x = [double]$a.target.x; y = [double]$a.target.y
		to_x = if ($a.action -eq 'drag') { [double]$a.target.to_x } else { $null }; to_y = if ($a.action -eq 'drag') { [double]$a.target.to_y } else { $null } }
}
$moves = @($moves | Sort-Object t)
if (-not $moves.Count) { throw "no clicks in $RunDir" }

# The edited copy's time: gameplay.mp4's, less the cuts before it (an action
# never falls in a cut; a glide that starts in one starts at its end).
$cuts = @()
$editedJson = Join-Path $RunDir 'edited.json'
if (Test-Path -LiteralPath $editedJson) { $cuts = @((Get-Content -Raw -LiteralPath $editedJson | ConvertFrom-Json).cuts | Sort-Object { [double]$_.video_start }) }
function Get-EditedTime([double]$t) {
	$removed = 0.0
	foreach ($c in $cuts) {
		$a = [double]$c.video_start; $b = [double]$c.video_end
		if ($t -ge $b) { $removed += $b - $a } elseif ($t -gt $a) { return $a - $removed } else { break }
	}
	$t - $removed
}

# The pointer and the ring, drawn for the video's size.
Add-Type -AssemblyName System.Drawing
function New-Marks([int]$W, [int]$H, [string]$Dir) {
	$s = $H / 480.0
	$ph = [int](26 * $s); $pw = [int](18 * $s)
	$bmp = [Drawing.Bitmap]::new($pw + 4, $ph + 4); $g = [Drawing.Graphics]::FromImage($bmp)
	$g.SmoothingMode = 'AntiAlias'
	[Drawing.PointF[]]$pts = @(@(0, 0), @(0, 20), @(5, 15.5), @(9, 24), @(12.5, 22.5), @(8.5, 14), @(15, 14)) | ForEach-Object { [Drawing.PointF]::new(1 + $_[0] * $s, 1 + $_[1] * $s) }
	$g.FillPolygon([Drawing.Brushes]::White, $pts)
	$pen = [Drawing.Pen]::new([Drawing.Color]::Black, [float][math]::Max(1.5, 1.6 * $s)); $g.DrawPolygon($pen, $pts)
	$g.Dispose(); $bmp.Save((Join-Path $Dir 'pointer.png'), [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
	$rd = [int](30 * $s)
	$bmp = [Drawing.Bitmap]::new($rd + 4, $rd + 4); $g = [Drawing.Graphics]::FromImage($bmp)
	$g.SmoothingMode = 'AntiAlias'
	$g.DrawEllipse([Drawing.Pen]::new([Drawing.Color]::FromArgb(230, 255, 214, 0), [float](4 * $s)), [float](2 + 2 * $s), [float](2 + 2 * $s), [float]($rd - 4 * $s), [float]($rd - 4 * $s))
	$g.DrawEllipse([Drawing.Pen]::new([Drawing.Color]::FromArgb(160, 0, 0, 0), [float](1 * $s)), [float]2, [float]2, [float]$rd, [float]$rd)
	$g.Dispose(); $bmp.Save((Join-Path $Dir 'ring.png'), [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
	[pscustomobject]@{ RingHalf = [int](($rd + 4) / 2) }
}

$results = foreach ($name in $Sources) {
	$src = Join-Path $RunDir $name
	if (-not (Test-Path -LiteralPath $src)) { continue }
	$edited = $name -like '*edited*'
	if ($edited -and -not $cuts.Count) { Write-Warning "no edited.json cuts for $name; marking it as gameplay.mp4's time" }
	$wh = (& ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 $src) -split ','
	$W = [int]$wh[0]; $H = [int]$wh[1]; $kx = $W / $GameWidth; $ky = $H / $GameHeight
	$work = Join-Path $RunDir ("marks-" + [IO.Path]::GetFileNameWithoutExtension($name))
	New-Item -ItemType Directory -Force -Path $work | Out-Null
	$m = New-Marks $W $H $work

	# The commands: the pointer's position over time, the ring on and off.
	$cmd = [Collections.Generic.List[string]]::new()
	$cmd.Add('0.000 overlay@ptr x -200, overlay@ptr y -200, overlay@ring x -200, overlay@ring y -200;')
	$px = $null; $py = $null; $lastT = -1.0; $lastFull = 0.0
	function Add-Pos([double]$t, [double]$x, [double]$y) {
		$tt = if ($edited) { Get-EditedTime $t } else { $t }
		if ($tt -lt $script:lastT) { $tt = $script:lastT }
		$script:lastT = $tt
		$cmd.Add(('{0} overlay@ptr x {1}, overlay@ptr y {2};' -f (F $tt), [int]($x * $kx), [int]($y * $ky)))
	}
	function Add-Glide([double]$t0, [double]$t1, $x0, $y0, [double]$x1, [double]$y1) {
		if ($null -eq $x0 -or $t1 - $t0 -lt 0.05) { Add-Pos $t0 $x1 $y1; return }
		$n = [math]::Max(2, [int](($t1 - $t0) * 30))
		for ($i = 1; $i -le $n; $i++) {
			$f = $i / $n; $e = $f * $f * (3 - 2 * $f)          # ease in and out
			Add-Pos ($t0 + ($t1 - $t0) * $f) ($x0 + ($x1 - $x0) * $e) ($y0 + ($y1 - $y0) * $e)
		}
	}
	foreach ($mv in $moves) {
		$start = [math]::Max($mv.t - $GlideSeconds, [math]::Max(0, $lastFull))
		Add-Glide $start $mv.t $px $py $mv.x $mv.y
		$px = $mv.x; $py = $mv.y
		$rt = if ($edited) { Get-EditedTime $mv.t } else { $mv.t }
		$cmd.Add(('{0} overlay@ring x {1}, overlay@ring y {2};' -f (F $rt), [int]($mv.x * $kx - $m.RingHalf), [int]($mv.y * $ky - $m.RingHalf)))
		$cmd.Add(('{0} overlay@ring x -200, overlay@ring y -200;' -f (F ($rt + $RingSeconds))))
		$lastFull = $mv.t
		if ($mv.action -eq 'drag') {
			Add-Glide $mv.t ($mv.t + 0.4) $px $py $mv.to_x $mv.to_y
			$px = $mv.to_x; $py = $mv.to_y; $lastFull = $mv.t + 0.4
		}
	}
	# sendcmd wants its intervals in order.
	$sorted = $cmd | Sort-Object { [double]($_ -split ' ', 2)[0] } -Stable
	[IO.File]::WriteAllLines((Join-Path $work 'marks.cmd'), [string[]]$sorted)
	[IO.File]::WriteAllText((Join-Path $work 'marks.filter'),
		"[0:v]sendcmd=f=marks.cmd[s];[s][1:v]overlay@ptr=x=-200:y=-200:shortest=1:eval=frame[p];[p][2:v]overlay@ring=x=-200:y=-200:shortest=1:eval=frame[v]")
	$out = Join-Path $RunDir ([IO.Path]::GetFileNameWithoutExtension($name) + '-marked.mp4')
	Push-Location -LiteralPath $work
	try {
		& ffmpeg -hide_banner -loglevel error -y -i $src -loop 1 -i pointer.png -loop 1 -i ring.png -/filter_complex marks.filter `
			-map '[v]' -map 0:a -c:v libx264 -preset medium -crf 18 -pix_fmt yuv420p -c:a copy -movflags +faststart $out
		if ($LASTEXITCODE -ne 0) { throw "marking $name failed ($LASTEXITCODE)" }
	} finally { Pop-Location }
	$d0 = [double](& ffprobe -v error -show_entries format=duration -of csv=p=0 $src)
	$d1 = [double](& ffprobe -v error -show_entries format=duration -of csv=p=0 $out)
	Remove-Item -LiteralPath $work -Recurse -Force
	[pscustomobject]@{ source = $src; file = $out; clicks = $moves.Count; source_s = [math]::Round($d0, 2); marked_s = [math]::Round($d1, 2) }
}
$results
