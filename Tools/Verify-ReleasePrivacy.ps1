[CmdletBinding()]
param(
    [Parameter()]
    [string] $Root = (Split-Path -Parent $PSScriptRoot),

    [Parameter()]
    [string[]] $ArchivePath = @()
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$resolvedRoot = (Resolve-Path -LiteralPath $Root).Path
$textExtensions = @(
    '.asmdef', '.asset', '.cs', '.gitignore', '.json', '.log', '.md', '.meta',
    '.ps1', '.txt', '.unity', '.vsconfig', '.xml', '.yaml', '.yml'
)
$sensitiveAdministratorName = 'Ad' + 'min'
$escapedAdministratorName = [regex]::Escape($sensitiveAdministratorName)
$usernameFieldRegex = '(?im)(?:^\s*' + $escapedAdministratorName + '\s*$|(?:^|[\s{,])"?(?:user(?:name)?|account(?:Name)?|owner)"?\s*[:=]\s*"?' + $escapedAdministratorName + '(?:"?\s*[,}\r\n]|$))'
$forbidden = @(
    @{ Name = 'machine identifier'; Regex = '(?i)Machine\s+Id' },
    @{ Name = 'license serial'; Regex = '(?i)(?:Serial\s+number\s+assigned|License\s+serial)' },
    @{ Name = 'session identifier'; Regex = '(?i)Session\s+Id' },
    @{ Name = 'correlation identifier'; Regex = '(?i)(?:External\s+)?Correlation\s+Id' },
    @{ Name = 'Windows user profile path'; Regex = '(?i)[A-Z]:[\\/]+Users[\\/]+' },
    @{ Name = 'workspace absolute path'; Regex = '(?i)[A-Z]:[\\/]+develop_tool[\\/]+' },
    @{ Name = 'temporary absolute path'; Regex = '(?i)[A-Z]:[\\/]+(?:Windows[\\/]+Temp|Temp|tmp)[\\/]+' }
    @{ Name = 'administrator username value'; Regex = $usernameFieldRegex }
)

function Test-TextName {
    param([Parameter(Mandatory)][string] $Name)
    $extension = [System.IO.Path]::GetExtension($Name).ToLowerInvariant()
    return $textExtensions -contains $extension -or [System.IO.Path]::GetFileName($Name) -eq '.gitignore'
}

function Find-PrivacyMatch {
    param(
        [Parameter(Mandatory)][string] $DisplayName,
        [Parameter(Mandatory)][string] $Content
    )

    foreach ($rule in $forbidden) {
        if ([regex]::IsMatch($Content, $rule.Regex)) {
            [PSCustomObject]@{ Source = $DisplayName; Rule = $rule.Name }
        }
    }
}

$findings = [System.Collections.Generic.List[object]]::new()
$scannedCount = 0
$gitDirectory = Join-Path $resolvedRoot '.git'
if (Test-Path -LiteralPath $gitDirectory) {
    $tracked = & git -C $resolvedRoot ls-files
    if ($LASTEXITCODE -ne 0) { throw 'git ls-files failed.' }
    foreach ($relativePath in $tracked) {
        if ($relativePath -eq 'Tools/Verify-ReleasePrivacy.ps1') { continue }
        if (-not (Test-TextName $relativePath)) { continue }
        $fullPath = Join-Path $resolvedRoot $relativePath
        if (-not (Test-Path -LiteralPath $fullPath -PathType Leaf)) { continue }
        $scannedCount++
        $content = [System.IO.File]::ReadAllText($fullPath)
        foreach ($finding in (Find-PrivacyMatch -DisplayName $relativePath -Content $content)) {
            $findings.Add($finding)
        }
    }
}
else {
    foreach ($file in Get-ChildItem -LiteralPath $resolvedRoot -File -Recurse) {
        if (-not (Test-TextName $file.Name)) { continue }
        $scannedCount++
        $relativePath = $file.FullName.Substring($resolvedRoot.TrimEnd('\', '/').Length).TrimStart('\', '/')
        $content = [System.IO.File]::ReadAllText($file.FullName)
        foreach ($finding in (Find-PrivacyMatch -DisplayName $relativePath -Content $content)) {
            $findings.Add($finding)
        }
    }
}

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
foreach ($archiveInput in $ArchivePath) {
    $resolvedArchive = (Resolve-Path -LiteralPath $archiveInput).Path
    $archive = [System.IO.Compression.ZipFile]::OpenRead($resolvedArchive)
    try {
        foreach ($entry in $archive.Entries) {
            if ($entry.FullName.Replace('\', '/') -eq 'Tools/Verify-ReleasePrivacy.ps1') { continue }
            foreach ($finding in (Find-PrivacyMatch -DisplayName ("{0}::{1}" -f [System.IO.Path]::GetFileName($resolvedArchive), $entry.FullName) -Content $entry.FullName)) {
                $findings.Add($finding)
            }
            if ($entry.Length -eq 0 -or -not (Test-TextName $entry.FullName)) { continue }
            $reader = [System.IO.StreamReader]::new($entry.Open(), [System.Text.Encoding]::UTF8, $true)
            try { $content = $reader.ReadToEnd() } finally { $reader.Dispose() }
            foreach ($finding in (Find-PrivacyMatch -DisplayName ("{0}::{1}" -f [System.IO.Path]::GetFileName($resolvedArchive), $entry.FullName) -Content $content)) {
                $findings.Add($finding)
            }
        }
    }
    finally {
        $archive.Dispose()
    }
}

if ($findings.Count -gt 0) {
    $findings | Sort-Object Source, Rule -Unique | Format-Table -AutoSize | Out-String | Write-Error
    exit 1
}

Write-Output ("Privacy scan passed: text files={0}; archives={1}; findings=0." -f $scannedCount, $ArchivePath.Count)
