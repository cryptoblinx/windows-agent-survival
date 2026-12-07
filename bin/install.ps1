# Copy every skill in skills\ into a Claude Code skills folder.
# Usage: .\bin\install.ps1                  -> ~\.claude\skills (all projects)
#        .\bin\install.ps1 -Project <path>  -> <path>\.claude\skills (one project)
param([string]$Project)

$ErrorActionPreference = 'Stop'
$repoDir = Split-Path -Parent $PSScriptRoot

if ($Project) {
    $target = Join-Path $Project '.claude\skills'
} else {
    $target = Join-Path $HOME '.claude\skills'
}

New-Item -ItemType Directory -Force -Path $target | Out-Null
Get-ChildItem -Directory (Join-Path $repoDir 'skills') | ForEach-Object {
    $dest = Join-Path $target $_.Name
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    Copy-Item (Join-Path $_.FullName 'SKILL.md') (Join-Path $dest 'SKILL.md') -Force
    Write-Output "installed $($_.Name)"
}
Write-Output "Done: $target. Restart Claude Code to load them."
