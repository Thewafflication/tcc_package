# Use PowerShell 7 extraction rather than the installer's Windows PowerShell.
$ErrorActionPreference = 'Stop'
$releaseBase = 'https://github.com/Thewafflication/wpm/releases/latest/download'
$toolRoot = Join-Path $env:RUNNER_TEMP 'wpm-tool'
New-Item -ItemType Directory -Force -Path $toolRoot | Out-Null
$index = Invoke-RestMethod "$releaseBase/index.json"
if ($index.version -ne 1) { throw 'Unsupported WPM repository index schema.' }
$packages = @($index.packages | Where-Object { $_.name -eq 'wpm' -and $_.arch -eq 'x64' })
if ($packages.Count -ne 1) { throw 'Expected exactly one x64 WPM package.' }
$asset = [string]$packages[0].url
if ($asset -notmatch '^wpm-x64-[0-9A-Za-z.-]+\.zip$') {
    throw 'Unexpected WPM package filename.'
}
$archive = Join-Path $toolRoot $asset
$publicKey = Join-Path $toolRoot 'wpm-release.public'
Invoke-WebRequest "$releaseBase/$asset" -OutFile $archive
Invoke-WebRequest "$releaseBase/wpm-release.public" -OutFile $publicKey
$packageDirectory = Join-Path $toolRoot 'package'
Expand-Archive -LiteralPath $archive -DestinationPath $packageDirectory
$wpm = Join-Path $packageDirectory 'wpm.exe'
if (-not (Test-Path -LiteralPath $wpm -PathType Leaf)) { throw 'WPM executable is missing.' }
& $wpm trust add $publicKey
if ($LASTEXITCODE -ne 0) { throw 'Could not trust the WPM release key.' }
& $wpm verify $archive
if ($LASTEXITCODE -ne 0) { throw 'WPM package verification failed.' }
& $wpm --version
if ($LASTEXITCODE -ne 0) { throw 'WPM version check failed.' }
Add-Content -LiteralPath $env:GITHUB_PATH -Value $packageDirectory
