<#
.SYNOPSIS
    Mount or unmount SelfDLer/agent-skills into local AI agent config directories on Windows.
.DESCRIPTION
    Uses directory junctions (no admin privileges required) so edits and `git pull` take effect immediately.
.EXAMPLE
    .\install.ps1
    .\install.ps1 -Target claude
    .\install.ps1 -Uninstall
#>
[CmdletBinding()]
param(
    [ValidateSet("agy-plugin", "agy-skills", "claude", "cursor", "codex")]
    [string]$Target = "agy-plugin",

    [switch]$Uninstall
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path $PSScriptRoot).Path
$PluginName = "selfdler-agent-skills"
$SkillsSource = Join-Path $RepoRoot "skills"

function Is-ReparsePoint {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    $item = Get-Item -LiteralPath $Path -Force
    return [bool]($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint)
}

function Mount-Junction {
    param(
        [string]$LinkPath,
        [string]$TargetPath
    )
    $parent = Split-Path -Parent $LinkPath
    if (-not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }

    if (Test-Path -LiteralPath $LinkPath) {
        if (Is-ReparsePoint -Path $LinkPath) {
            $currentTarget = (Get-Item -LiteralPath $LinkPath -Force).Target
            if ($currentTarget -eq $TargetPath) {
                Write-Host "[OK] Already linked: $LinkPath -> $TargetPath" -ForegroundColor Green
                return
            }
            Write-Host "[UPDATE] Replacing existing link: $LinkPath" -ForegroundColor Yellow
            (Get-Item -LiteralPath $LinkPath -Force).Delete()
        } else {
            throw "Refusing to overwrite non-link path: $LinkPath. Please back up or remove it manually."
        }
    }

    New-Item -ItemType Junction -Path $LinkPath -Target $TargetPath | Out-Null
    Write-Host "[LINKED] $LinkPath -> $TargetPath" -ForegroundColor Cyan
}

function Unmount-Junction {
    param(
        [string]$LinkPath,
        [string]$ExpectedTarget
    )
    if (-not (Test-Path -LiteralPath $LinkPath)) {
        Write-Host "[SKIP] Not present: $LinkPath" -ForegroundColor DarkGray
        return
    }
    if (-not (Is-ReparsePoint -Path $LinkPath)) {
        Write-Warning "Skipping non-link path (will not delete real directory): $LinkPath"
        return
    }
    $currentTarget = (Get-Item -LiteralPath $LinkPath -Force).Target
    if ($currentTarget -and ($currentTarget -ne $ExpectedTarget)) {
        Write-Warning "Skipping link pointing elsewhere ($currentTarget): $LinkPath"
        return
    }
    (Get-Item -LiteralPath $LinkPath -Force).Delete()
    Write-Host "[REMOVED] $LinkPath" -ForegroundColor Yellow
}

if ($Target -eq "agy-plugin") {
    $linkPath = Join-Path $env:USERPROFILE ".gemini\config\plugins\$PluginName"
    if ($Uninstall) {
        Unmount-Junction -LinkPath $linkPath -ExpectedTarget $RepoRoot
    } else {
        Mount-Junction -LinkPath $linkPath -TargetPath $RepoRoot
        Write-Host "`nDone. Restart or open a new turn in Antigravity to load '$PluginName'." -ForegroundColor Green
    }
    exit 0
}

$destBase = switch ($Target) {
    "agy-skills" { Join-Path $env:USERPROFILE ".gemini\config\skills" }
    "claude"     { Join-Path $env:USERPROFILE ".claude\skills" }
    "cursor"     { Join-Path $env:USERPROFILE ".cursor\skills" }
    "codex"      { Join-Path $env:USERPROFILE ".codex\skills" }
}

$skillDirs = Get-ChildItem -LiteralPath $SkillsSource -Directory | Where-Object {
    Test-Path -LiteralPath (Join-Path $_.FullName "SKILL.md")
}

if (-not $skillDirs) {
    Write-Warning "No valid skills (containing SKILL.md) found under $SkillsSource."
    exit 0
}

foreach ($dir in $skillDirs) {
    $linkPath = Join-Path $destBase $dir.Name
    if ($Uninstall) {
        Unmount-Junction -LinkPath $linkPath -ExpectedTarget $dir.FullName
    } else {
        Mount-Junction -LinkPath $linkPath -TargetPath $dir.FullName
    }
}
