#!/usr/bin/env pwsh
# Link this checkout's skills and OpenCode agents into a project.
# Windows-specific: directory junctions need no administrator rights.
# For Linux and macOS, use scripts/link-project.sh instead.

[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string] $Target = (Get-Location).Path,

    [switch] $IncludeInProgress,
    [switch] $SkipAgents,
    [switch] $Force
)

$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
$Buckets = @("engineering", "productivity")
if ($IncludeInProgress) { $Buckets += "in-progress" }

if (-not (Test-Path -LiteralPath $Target)) {
    New-Item -ItemType Directory -Path $Target -Force | Out-Null
}
$Target = (Resolve-Path -LiteralPath $Target).Path

function Link-Directory {
    param([string] $Source, [string] $Destination)

    $item = Get-Item -LiteralPath $Destination -Force -ErrorAction SilentlyContinue
    if ($item -and ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint)) {
        if (@($item.Target) -contains $Source) {
            Write-Host "unchanged $Destination"
            return $false
        }
        [System.IO.Directory]::Delete($Destination, $false)
    } elseif ($item) {
        if (-not $Force) {
            Write-Warning "skip (exists, not a junction): $Destination"
            return $false
        }
        Remove-Item -LiteralPath $Destination -Recurse -Force
    }

    New-Item -ItemType Junction -Path $Destination -Target $Source | Out-Null
    Write-Host "linked $Destination -> $Source"
    return $true
}

$SkillsRoot = Join-Path $Target ".agents/skills"
New-Item -ItemType Directory -Path $SkillsRoot -Force | Out-Null

$linked = 0
$skipped = 0
foreach ($bucket in $Buckets) {
    $bucketPath = Join-Path $RepoRoot "skills/$bucket"
    if (-not (Test-Path -LiteralPath $bucketPath)) { continue }

    foreach ($skillDir in Get-ChildItem -LiteralPath $bucketPath -Directory) {
        $skillFile = Join-Path $skillDir.FullName "SKILL.md"
        if (-not (Test-Path -LiteralPath $skillFile)) { continue }

        $destination = Join-Path $SkillsRoot $skillDir.Name
        if (Link-Directory -Source $skillDir.FullName -Destination $destination) {
            $linked++
        } else {
            $skipped++
        }
    }
}

if (-not $SkipAgents) {
    $agentsSource = Join-Path $RepoRoot "opencode/agents"
    if (Test-Path -LiteralPath $agentsSource) {
        $agentsDestination = Join-Path $Target ".opencode/agents"
        New-Item -ItemType Directory -Path (Split-Path -Parent $agentsDestination) -Force | Out-Null
        if (Link-Directory -Source $agentsSource -Destination $agentsDestination) {
            $linked++
        } else {
            $skipped++
        }
    }
}

Write-Host ""
Write-Host "Linked $linked item(s) into $Target; $skipped unchanged or skipped."
Write-Host "Next: add .agents/skills/ and .opencode/agents/ to .gitignore, and remove any duplicate implementer/reviewer entries from opencode.jsonc."
