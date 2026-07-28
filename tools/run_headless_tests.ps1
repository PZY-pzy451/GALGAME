param(
    [string]$GodotExecutable = $env:GODOT_BIN,
    [int]$QuitAfterFrames = 10000
)

$ErrorActionPreference = "Stop"
$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$manifestPath = Join-Path $projectRoot "tests\test_manifest.json"
$manifest = Get-Content -Raw -Encoding utf8 $manifestPath | ConvertFrom-Json

if ([string]::IsNullOrWhiteSpace($GodotExecutable)) {
    $godotCommand = Get-Command "godot" -ErrorAction SilentlyContinue
    if ($null -ne $godotCommand) {
        $GodotExecutable = $godotCommand.Source
    }
}

if (
    [string]::IsNullOrWhiteSpace($GodotExecutable) -or
    -not (Test-Path -LiteralPath $GodotExecutable -PathType Leaf)
) {
    throw "Godot was not found. Set -GodotExecutable or GODOT_BIN to the Godot 4.7.1 console executable."
}

$versionOutput = & $GodotExecutable --version
if ($LASTEXITCODE -ne 0 -or $versionOutput -notmatch "^4\.7\.1") {
    throw "Godot 4.7.1 is required. Actual version: $versionOutput"
}

$completed = 0
foreach ($test in $manifest.headless_tests) {
    Write-Host ("[{0}/{1}] {2}" -f ($completed + 1), $manifest.headless_tests.Count, $test.id)
    & $GodotExecutable `
        --headless `
        --path $projectRoot `
        --scene $test.scene `
        --quit-after $QuitAfterFrames
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Test failed: $($test.id) ($($test.scene))"
        exit $LASTEXITCODE
    }
    $completed += 1
}

Write-Host "HEADLESS_SUITE_OK: $completed tests"
exit 0
