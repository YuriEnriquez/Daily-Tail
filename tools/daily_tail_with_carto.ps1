param(
  [ValidateSet('run', 'apk', 'delivery-apk')]
  [string]$Mode = 'run'
)

$projectRoot = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $projectRoot
if ($Mode -eq 'apk') {
  flutter build apk --release --flavor dailyTail -t lib/main.dart
} elseif ($Mode -eq 'delivery-apk') {
  flutter build apk --release --flavor delivery -t lib/delivery_app.dart
} else {
  flutter run --flavor dailyTail -t lib/main.dart
}
exit $LASTEXITCODE
