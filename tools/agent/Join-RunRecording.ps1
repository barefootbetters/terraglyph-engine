<#
.SYNOPSIS
WP-146: a run's recording segments, muxed and joined into gameplay.mp4.

.DESCRIPTION
Finds the run's segments from its run.jsonl (recording_start events), muxes
each into recording\seg-NNN\segment.mp4 (Join-TgRecording), joins them into
gameplay.mp4 (Join-TgSegments, which also writes the per-segment spans to
gameplay.json), checks it with ffprobe, and unless -NoEditedCopy makes
gameplay-edited.mp4 (New-EditedCopy.ps1) and, unless -NoClickMarks, its copy
with the agent's clicks drawn in, gameplay-edited-marked.mp4
(Add-ClickMarks.ps1). The masters are never changed, so
this can be run again on a finished run. The agent run calls it at the end.

Returns the file, the segments, ffprobe's view and the edited copy's summary.

.EXAMPLE
pwsh tools/agent/Join-RunRecording.ps1 -RunDir C:\pcloud\scooby-engine\agent-runs\<run>
#>
[CmdletBinding()]
param([Parameter(Mandatory)][string]$RunDir, [switch]$NoEditedCopy, [switch]$NoClickMarks)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'TerraGlyphAgent.psm1')

$starts = @(Get-Content -LiteralPath (Join-Path $RunDir 'run.jsonl') | Where-Object { $_ -match '"type":"recording_start"' } | ForEach-Object { $_ | ConvertFrom-Json })
if (-not $starts.Count) { throw "no recording in $RunDir" }
$problems = [Collections.Generic.List[object]]::new()
$parts = foreach ($r in $starts) {
	$seg = if ($r.PSObject.Properties['segment']) { [int]$r.segment } else { 0 }
	$rec = [pscustomobject]@{ Video = $r.video; Audio = $r.audio; T0 = [int64]$r.t0_unix_us; Dir = (Split-Path $r.video) }
	try {
		$m = Join-TgRecording -Recording $rec -OutFile (Join-Path $rec.Dir $(if ($seg) { 'segment.mp4' } else { 'joined.mp4' }))
		[pscustomobject]@{ Segment = $seg; T0 = $rec.T0; Mp4 = $m }
	} catch {
		$problems.Add([pscustomobject]@{ segment = $seg; error = "$($_.Exception.Message)" })
	}
}
$parts = @($parts)
if (-not $parts.Count) { throw "no usable segment in $RunDir" }
$joined = Join-TgSegments -Parts $parts -OutFile (Join-Path $RunDir 'gameplay.mp4')
$joined | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $RunDir 'gameplay.json') -Encoding utf8
$media = Test-TgMedia $joined.File
$edited = $null; $editError = $null; $marked = $null; $markError = $null
if (-not $NoEditedCopy) {
	try { $edited = & (Join-Path $PSScriptRoot 'New-EditedCopy.ps1') -RunDir $RunDir }
	catch { $editError = "$($_.Exception.Message)" }
	# The edited copy with the agent's clicks drawn in (Add-ClickMarks.ps1).
	if ($edited -and -not $NoClickMarks) {
		try { $marked = & (Join-Path $PSScriptRoot 'Add-ClickMarks.ps1') -RunDir $RunDir -Sources 'gameplay-edited.mp4' }
		catch { $markError = "$($_.Exception.Message)" }
	}
}
[pscustomobject]@{ File = $joined.File; Segments = $joined.Segments; Unusable = $problems; Media = $media; Edited = $edited; EditedError = $editError; Marked = $marked; MarkedError = $markError }
