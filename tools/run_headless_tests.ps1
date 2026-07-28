param(
    [string]$GodotExecutable = $env:GODOT_BIN,
    [int]$QuitAfterFrames = 10000,
    [string]$ManifestPath = "",
    [string]$SuccessMarker = "HEADLESS_SUITE_OK"
)

$ErrorActionPreference = "Stop"
$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
if ([string]::IsNullOrWhiteSpace($ManifestPath)) {
    $ManifestPath = Join-Path $projectRoot "tests\test_manifest.json"
}
elseif (-not [System.IO.Path]::IsPathRooted($ManifestPath)) {
    $ManifestPath = Join-Path $projectRoot $ManifestPath
}

if (-not (Test-Path -LiteralPath $ManifestPath -PathType Leaf)) {
    throw "Test manifest was not found: $ManifestPath"
}

$ManifestPath = (Resolve-Path -LiteralPath $ManifestPath).Path
$manifest = Get-Content -Raw -Encoding utf8 $ManifestPath | ConvertFrom-Json
$testEntries = @($manifest.headless_tests)
if ($testEntries.Count -eq 0) {
    throw "Test manifest has no headless tests: $ManifestPath"
}

$seenIds = @{}
$seenScenes = @{}
foreach ($test in $testEntries) {
    $testId = [string]$test.id
    $scenePath = [string]$test.scene
    if ([string]::IsNullOrWhiteSpace($testId)) {
        throw "Test manifest contains an empty test ID: $ManifestPath"
    }
    if ($seenIds.ContainsKey($testId)) {
        throw "Test manifest contains duplicate ID: $testId"
    }
    if (-not $scenePath.StartsWith("res://")) {
        throw "Test scene must use a res:// path: $scenePath"
    }
    if ($seenScenes.ContainsKey($scenePath)) {
        throw "Test manifest contains duplicate scene: $scenePath"
    }
    $sceneRelativePath = $scenePath.Substring(6).Replace(
        "/",
        [System.IO.Path]::DirectorySeparatorChar
    )
    $sceneFilePath = Join-Path $projectRoot $sceneRelativePath
    if (-not (Test-Path -LiteralPath $sceneFilePath -PathType Leaf)) {
        throw "Test scene was not found: $scenePath"
    }
    $seenIds[$testId] = $true
    $seenScenes[$scenePath] = $true
}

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
foreach ($test in $testEntries) {
    Write-Host ("[{0}/{1}] {2}" -f ($completed + 1), $testEntries.Count, $test.id)
    $testOutput = & $GodotExecutable `
        --headless `
        --path $projectRoot `
        --scene $test.scene `
        --quit-after $QuitAfterFrames 2>&1
    $testExitCode = $LASTEXITCODE
    $testOutput | ForEach-Object {
        Write-Host $_
    }
    $testOutputText = $testOutput -join [Environment]::NewLine
    $hasSuccessMarker = $testOutputText -match (
        "(?m)^[A-Z0-9_]+_OK(?::.*)?\s*$"
    )
    if ($testExitCode -ne 0 -or -not $hasSuccessMarker) {
        $failureMessage = (
            "Test failed or emitted no explicit _OK marker " +
            (
                "(exit code {0}): {1} ({2})" -f
                $testExitCode, $test.id, $test.scene
            )
        )
        throw $failureMessage
    }
    $completed += 1
}

Write-Host "${SuccessMarker}: $completed tests"
