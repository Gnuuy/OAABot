# Builds the committed code and publishes it as a GitHub release. Needs GitHub's command-line tool, logged in
# with "gh auth login". Commit and push first; it stops if anything isn't on GitHub yet.
#   .\deploy\release.ps1 1.0.1
#
# The notes list the commits since the last release unless you write your own with -Notes "What changed".
# Add -DryRun to build and see the notes without publishing.
param(
    [Parameter(Mandatory)][string]$Version,
    [string]$Notes,
    [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$archive = Join-Path $root 'publish\oaabot-linux-x64.tar.gz'

function Assert-Success([string]$message) { if ($LASTEXITCODE -ne 0) { throw $message } }

$encoding = [Console]::OutputEncoding
Push-Location $root
try {
    [Console]::OutputEncoding = [Text.Encoding]::UTF8   # keeps special letters in commit messages intact
    if ($Version -notmatch '^\d+\.\d+\.\d+$') { throw "'$Version' isn't a version number like 1.0.1." }
    $tag = "v$Version"

    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw 'gh is missing. Install it with: winget install --id GitHub.cli' }
    $login = gh api user --jq .login
    Assert-Success 'gh is not logged in. Run: gh auth login'

    if (git status --porcelain) { throw 'There are uncommitted changes. Commit and push them first.' }
    git fetch -q --tags
    Assert-Success 'Could not reach GitHub.'
    $commit = git rev-parse HEAD
    $pushed = git rev-parse '@{upstream}'
    Assert-Success 'This branch is not on GitHub yet. Push it first.'
    if ($commit -ne $pushed) { throw 'This branch and GitHub differ. Push or pull first.' }
    if (git tag --list $tag) { throw "$tag already exists. Pick a higher version." }

    $last = git tag --list 'v*' --sort=-v:refname | Select-Object -First 1
    if (-not $Notes) {
        $range = if ($last) { "$last..HEAD" } else { 'HEAD' }
        $Notes = (git log --no-merges --format='- %s' $range) -join "`n"
        if (-not $Notes) { throw "Nothing has changed since $last." }
    }

    & (Join-Path $PSScriptRoot 'publish.ps1')
    if ((git status --porcelain) -or (git rev-parse HEAD) -ne $commit) { throw 'The code changed during the build. Run this again.' }

    Write-Host "`nOAABot $tag as $login`n$Notes`n"
    if ($DryRun) { Write-Host 'Dry run: nothing was published.'; return }

    $notesFile = Join-Path $root 'publish\notes.md'
    [IO.File]::WriteAllText($notesFile, $Notes)
    gh release create $tag $archive --target $commit --title "OAABot $tag" --notes-file $notesFile
    Assert-Success 'Publishing failed. Check the releases page on GitHub before trying again.'
} finally {
    Pop-Location
    [Console]::OutputEncoding = $encoding
}
