<#
.SYNOPSIS
Fetches the local speech-to-text the agent uses to read spoken lines (WP-146, D6).

.DESCRIPTION
Downloads, into a folder outside git and outside the MSYS2 toolchain:
  - whisper-bin-x64.zip, the CPU build from the official whisper.cpp release
    (github.com/ggml-org/whisper.cpp), unpacked into bin\;
  - a ggml model from the whisper.cpp model repo on Hugging Face
    (huggingface.co/ggerganov/whisper.cpp), checked against the SHA-256 the
    repo serves for it.
Skips what is already there.

.EXAMPLE
pwsh tools/agent/Install-Whisper.ps1
#>
[CmdletBinding()]
param(
	[string]$Dir = (Join-Path $env:LOCALAPPDATA 'terraglyph-agent\whisper'),
	[string]$Release = 'b5907',
	[ValidateSet('base.en', 'small.en', 'medium.en')][string]$Model = 'small.en'
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
New-Item -ItemType Directory -Force $Dir | Out-Null

$bin = Join-Path $Dir 'bin'
if (-not (Get-ChildItem $bin -Recurse -Filter 'whisper-cli.exe' -ErrorAction SilentlyContinue)) {
	$zip = Join-Path $Dir 'whisper-bin-x64.zip'
	Invoke-WebRequest -Uri "https://github.com/ggml-org/whisper.cpp/releases/download/$Release/whisper-bin-x64.zip" -OutFile $zip
	Expand-Archive -LiteralPath $zip -DestinationPath $bin -Force
	Remove-Item -LiteralPath $zip
}
$cli = Get-ChildItem $bin -Recurse -Filter 'whisper-cli.exe' | Select-Object -First 1
if (-not $cli) { throw "no whisper-cli.exe in the $Release zip" }

$modelFile = Join-Path $Dir "ggml-$Model.bin"
$url = "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-$Model.bin"
if (-not (Test-Path $modelFile)) {
	# The repo's redirect carries the file's SHA-256 (X-Linked-ETag); read it
	# without following the redirect.
	$h = [Net.Http.HttpClientHandler]::new(); $h.AllowAutoRedirect = $false
	$http = [Net.Http.HttpClient]::new($h)
	$resp = $http.SendAsync([Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Head, $url)).GetAwaiter().GetResult()
	$vals = $null
	$sha = if ($resp.Headers.TryGetValues('X-Linked-ETag', [ref]$vals)) { "$($vals | Select-Object -First 1)".Trim('"').ToLowerInvariant() } else { '' }
	$http.Dispose()
	if ($sha -notmatch '^[0-9a-f]{64}$') { throw "no SHA-256 for ggml-$Model.bin from the model repo" }
	$part = "$modelFile.part"
	Invoke-WebRequest -Uri $url -OutFile $part
	$got = (Get-FileHash -Algorithm SHA256 $part).Hash.ToLowerInvariant()
	if ($got -ne $sha) { Remove-Item $part; throw "ggml-$Model.bin SHA-256 $got, expected $sha" }
	Move-Item $part $modelFile
}
[pscustomobject]@{ Cli = $cli.FullName; Model = $modelFile; ModelMB = [math]::Round((Get-Item $modelFile).Length / 1MB) }
