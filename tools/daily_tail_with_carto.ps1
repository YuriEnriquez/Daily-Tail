param(
  [ValidateSet('run', 'apk')]
  [string]$Mode = 'run'
)

$projectRoot = Split-Path -Parent $PSScriptRoot
$keyFile = Join-Path $projectRoot 'carto_api_key.txt'
if (-not (Test-Path -LiteralPath $keyFile)) {
  throw "Create carto_api_key.txt in the project root and paste your CARTO Basemaps key into it. This file is ignored by Git."
}

$cartoKey = [System.IO.File]::ReadAllText($keyFile).Trim()
if ([string]::IsNullOrWhiteSpace($cartoKey)) {
  throw 'carto_api_key.txt is empty. Paste your CARTO Basemaps key into it.'
}

Set-Location -LiteralPath $projectRoot
$define = "--dart-define=CARTO_API_KEY=$cartoKey"
if ($Mode -eq 'apk') {
  flutter build apk --release $define
} else {
  flutter run $define
}
exit $LASTEXITCODE
