param(
    [string]$GodotExecutable = $env:GODOT_BIN,
    [int]$QuitAfterFrames = 10000
)

$ErrorActionPreference = "Stop"
$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$baseManifestPath = Join-Path $projectRoot "tests\test_manifest.json"
$v7ManifestPath = Join-Path $projectRoot "tests\v7_test_manifest.json"
$baseRunner = Join-Path $PSScriptRoot "run_headless_tests.ps1"
$v7Runner = Join-Path $PSScriptRoot "run_v7_headless_tests.ps1"

& $baseRunner `
    -GodotExecutable $GodotExecutable `
    -QuitAfterFrames $QuitAfterFrames

& $v7Runner `
    -GodotExecutable $GodotExecutable `
    -QuitAfterFrames $QuitAfterFrames

$baseManifest = Get-Content -Raw -Encoding utf8 $baseManifestPath | ConvertFrom-Json
$v7Manifest = Get-Content -Raw -Encoding utf8 $v7ManifestPath | ConvertFrom-Json
$baseCount = @($baseManifest.headless_tests).Count
$v7Count = @($v7Manifest.headless_tests).Count
$totalCount = $baseCount + $v7Count
Write-Host "ALL_HEADLESS_SUITES_OK: $totalCount tests"
