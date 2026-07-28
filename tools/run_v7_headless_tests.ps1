param(
    [string]$GodotExecutable = $env:GODOT_BIN,
    [int]$QuitAfterFrames = 10000
)

$ErrorActionPreference = "Stop"
$runner = Join-Path $PSScriptRoot "run_headless_tests.ps1"

& $runner `
    -GodotExecutable $GodotExecutable `
    -QuitAfterFrames $QuitAfterFrames `
    -ManifestPath "tests\v7_test_manifest.json" `
    -SuccessMarker "V7_N00_N17_SUITE_OK"
