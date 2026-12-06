<#
.SYNOPSIS
Builds a clip-name-to-text table of a TerraGlyph game's spoken lines (WP-146, D6).

.DESCRIPTION
The Gen 1 games have no subtitle text: their lines exist only as audio in
Voice.dat. This reads Voice.dat as the engine does (sound_archive.cpp: a
header, clips on 2,048-byte sectors, the name index at the end), writes each
clip as a 16 kHz mono WAV, transcribes them all with whisper.cpp
(Install-Whisper.ps1), and writes one JSON table:
  { "model": ..., "source": ..., "clips": { "<clip name>": { "text": ..., "seconds": ... } } }
The agent looks a clip up when the engine log says it is playing, so the
model is told what the player heard.

Reads the user's own game data and never changes it. The WAVs and the table
are derived from the game, so they stay out of git: the WAVs under
-WorkDir, the table under C:\pcloud\scooby-engine\agent-data\ by default.

.EXAMPLE
pwsh tools/agent/Export-VoiceText.ps1 -GamePath C:\pcloud\scooby-engine\wp-085-showdown-copy\scooby -Game showdown
#>
[CmdletBinding()]
param(
	[Parameter(Mandatory)][string]$GamePath,
	[Parameter(Mandatory)][string]$Game,
	[string]$OutFile,
	[string]$WhisperDir = (Join-Path $env:LOCALAPPDATA 'terraglyph-agent\whisper'),
	[string]$Model = 'small.en',
	[string]$WorkDir = (Join-Path $env:LOCALAPPDATA "terraglyph-agent\voice-wav"),
	[string]$Match = '.',
	[int]$Workers = 3,
	[int]$Threads = [Math]::Max(4, [Math]::Floor(([Environment]::ProcessorCount - 2) / 3)),
	[int]$Batch = 100,
	[switch]$ExtractOnly
)
$ErrorActionPreference = 'Stop'
if (-not $OutFile) { $OutFile = "C:\pcloud\scooby-engine\agent-data\$Game-voice-text.json" }
$cli = Get-ChildItem (Join-Path $WhisperDir 'bin') -Recurse -Filter 'whisper-cli.exe' -ErrorAction SilentlyContinue | Select-Object -First 1
$modelFile = Join-Path $WhisperDir "ggml-$Model.bin"
if (-not $ExtractOnly -and (-not $cli -or -not (Test-Path $modelFile))) { throw "no whisper in $WhisperDir; run Install-Whisper.ps1" }
$voice = Join-Path $GamePath 'Voice.dat'
$wavDir = Join-Path $WorkDir $Game
New-Item -ItemType Directory -Force $wavDir, (Split-Path $OutFile) | Out-Null

# --- Read Voice.dat (layout from engines/terraglyph/sound_archive.cpp) ---
$fs = [IO.File]::OpenRead($voice)
$br = [IO.BinaryReader]::new($fs)
try {
	$version = $br.ReadUInt32(); $count = $br.ReadUInt32(); $index = $br.ReadUInt32()
	if ($version -ne 1 -or ($fs.Length - $index) / 68 -ne $count) { throw "$voice`: unexpected header (version $version, $count clips, index $index)" }
	$fs.Position = $index
	$clips = for ($i = 0; $i -lt $count; $i++) {
		$off = $br.ReadUInt32()
		$raw = $br.ReadBytes(64)
		$nul = [Array]::IndexOf($raw, [byte]0)
		[pscustomobject]@{ Name = [Text.Encoding]::ASCII.GetString($raw, 0, $nul); Offset = [int64]$off }
	}
	$clips = @($clips | Sort-Object Offset)
	$todo = [Collections.Generic.List[object]]::new()
	foreach ($c in $clips) {
		if ($c.Name -notmatch $Match) { continue }
		$fs.Position = $c.Offset
		$size = $br.ReadUInt32(); $rate = $br.ReadUInt32(); $ch = $br.ReadByte(); $bits = $br.ReadByte()
		$null = $br.ReadBytes(4); $lip = $br.ReadUInt16()
		$head = [Math]::Ceiling((16 + $lip) / 2048) * 2048
		$wav = Join-Path $wavDir ($c.Name + '.wav')
		if (-not (Test-Path $wav)) {
			$fs.Position = $c.Offset + $head
			$pcm = $br.ReadBytes($size)
			# Whisper wants 16 kHz mono: write the clip as it is, then resample.
			$native = "$wav.native.wav"
			$ms = [IO.MemoryStream]::new(); $w = [IO.BinaryWriter]::new($ms)
			$align = $ch * $bits / 8
			$w.Write([Text.Encoding]::ASCII.GetBytes('RIFF')); $w.Write([int](36 + $size)); $w.Write([Text.Encoding]::ASCII.GetBytes('WAVEfmt '))
			$w.Write([int]16); $w.Write([int16]1); $w.Write([int16]$ch); $w.Write([int]$rate); $w.Write([int]($rate * $align)); $w.Write([int16]$align); $w.Write([int16]$bits)
			$w.Write([Text.Encoding]::ASCII.GetBytes('data')); $w.Write([int]$size); $w.Write($pcm); $w.Flush()
			[IO.File]::WriteAllBytes($native, $ms.ToArray())
			& ffmpeg -hide_banner -loglevel error -y -i $native -ar 16000 -ac 1 -c:a pcm_s16le $wav
			if ($LASTEXITCODE -ne 0) { throw "ffmpeg failed on $($c.Name)" }
			Remove-Item -LiteralPath $native
		}
		$todo.Add([pscustomobject]@{ Name = $c.Name; Wav = $wav; Seconds = [math]::Round($size / ($rate * $ch * $bits / 8), 2) })
	}
}
finally { $br.Dispose(); $fs.Dispose() }
Write-Host "$($todo.Count) of $count clips extracted to $wavDir"
if ($ExtractOnly) { return }

# --- Transcribe: batches of clips per whisper-cli run (the model loads once a
# batch, and the command line stays short), several runs side by side ---
$pending = @($todo | Where-Object { -not (Test-Path "$($_.Wav).txt") } | ForEach-Object Wav)
$batches = for ($i = 0; $i -lt $pending.Count; $i += $Batch) { , @($pending[$i..([Math]::Min($i + $Batch, $pending.Count) - 1)]) }
Write-Host "$($pending.Count) clips to transcribe in $(@($batches).Count) batches, $Workers at a time"
$failed = @($batches | ForEach-Object -ThrottleLimit $Workers -Parallel {
	$argv = @('-m', $using:modelFile, '-t', "$using:Threads", '-l', 'en', '-nt', '-otxt', '-np')
	foreach ($f in $_) { $argv += @('-f', $f) }
	& $using:cli.FullName @argv 2>$null | Out-Null
	if ($LASTEXITCODE -ne 0) { "exit $LASTEXITCODE on the batch from $(Split-Path -Leaf $_[0])" }
})
if ($failed.Count) { throw "whisper-cli: $($failed -join '; ')" }

$table = [ordered]@{}
foreach ($c in $todo) {
	$txt = if (Test-Path "$($c.Wav).txt") { ((Get-Content -LiteralPath "$($c.Wav).txt") -join ' ').Trim() -replace '\s+', ' ' } else { $null }
	$table[$c.Name] = [ordered]@{ text = $txt; seconds = $c.Seconds }
}
[ordered]@{
	game = $Game; source = 'Voice.dat'; model = "whisper.cpp ggml-$Model"; created = (Get-Date).ToString('o')
	note = 'Machine transcription of the game''s own voice clips; derived from the game data, kept out of git.'
	clips = $table
} | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $OutFile -Encoding utf8
"$($table.Count) clips -> $OutFile"
