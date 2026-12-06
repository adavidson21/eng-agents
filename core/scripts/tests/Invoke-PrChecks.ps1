<#
.SYNOPSIS
    Runs a teammate's pull request against the repo's own checks, for /pr-review run: the regression suite (with the
    acceptance flows it covers) and the UI checks, in a throwaway worktree of the PR's commit.

.DESCRIPTION
    Reads .work/pr-<id>/context.md (written by Get-PullRequest.ps1 or Get-GitHubPullRequest.ps1) for the repo folder,
    the source commit and the merge base. Then, from the workspace root:

    1. Makes a detached worktree of the source commit at .worktrees/pr-<id>/<repo>. Your own checkout is never touched.
    2. Gives it dependencies: the repo guide's Regression tests Install row when there is one (Test-Suite.ps1 runs it),
       else a link to the repo folder's own node_modules when it has one (fast; fine unless the PR changes packages).
    3. Runs Test-Suite.ps1 -Name after -Base <merge base>. When that fails, runs the suite on the merge base too
       (-Name before) and then the PR again, so failures that were already on the base are not blamed on the PR.
    4. Runs Test-Ui.ps1 -Name after -Base <merge base> when the guide has a UI checks table (screenshots, console
       errors, page text). It skips itself when the PR touches no UI files.
    5. Removes the worktrees (the node_modules link first, so the repo's own packages are never deleted).

    Results go to the PR folder: tests/results-after.json (with flows), ui/. Nothing is posted anywhere.
    It runs the PR's code on this computer, like checking the branch out would.

    Prints the Tests line and the UI line, then always ends with one line:
    "Checks: PASS ...", "Checks: FAIL ..." or "Checks: SKIPPED <why>". It never fails the calling command (exit 0).

.EXAMPLE
    .\Invoke-PrChecks.ps1 -PrFolder .work\pr-4812
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$PrFolder,
    [string]$Workspace = ".",
    [int]$TimeoutSeconds = 1200
)

$ErrorActionPreference = "Stop"
function Done([string]$Line) { Write-Output $Line; exit 0 }
function Invoke-PrGit([string[]]$GitArgs) {
    $ErrorActionPreference = "Continue"
    $o = & git @GitArgs 2>&1 | Out-String
    return [pscustomobject]@{ Code = $LASTEXITCODE; Out = $o.Trim() }
}
function Get-Last($Lines, [string]$Prefix) {
    $l = @($Lines | Where-Object { "$_" -match "^$Prefix" } | Select-Object -Last 1)
    if ($l.Count) { return "$($l[0])" }
    return "$Prefix SKIPPED no result line"
}

$ws = (Resolve-Path -LiteralPath $Workspace).Path
if (-not (Test-Path -LiteralPath $PrFolder)) { Done "Checks: SKIPPED no PR folder at $PrFolder" }
$pr = (Resolve-Path -LiteralPath $PrFolder).Path
$ctxFile = Join-Path $pr "context.md"
if (-not (Test-Path -LiteralPath $ctxFile)) { Done "Checks: SKIPPED no context.md in $PrFolder (run /pr-review first)" }
$ctx = Get-Content -LiteralPath $ctxFile -Raw

$folder = if ($ctx -match '(?m)^- Repo: .*\(folder `([^`]+)`\)') { $Matches[1] } else { $null }
$src = if ($ctx -match '(?m)^- Source commit: ([0-9a-fA-F]{7,40})') { $Matches[1] } else { $null }
$mb = if ($ctx -match '(?m)^- Merge base: ([0-9a-fA-F]{7,40})') { $Matches[1] } else { $null }
if (-not $folder -or -not $src -or -not $mb) { Done "Checks: SKIPPED context.md has no repo folder, source commit or merge base" }
if ($folder -match '(^|[\\/])\.\.?([\\/]|$)') { Done "Checks: SKIPPED the repo folder is not inside the workspace" }
$repo = Join-Path $ws $folder
if (-not (Test-Path -LiteralPath (Join-Path $repo ".git"))) { Done "Checks: SKIPPED $folder is not a git repo in the workspace" }

$guide = Join-Path $repo "AGENTS.local.md"
if (-not (Test-Path -LiteralPath $guide)) { $guide = Join-Path $repo "AGENTS.md" }
if (-not (Test-Path -LiteralPath $guide)) { Done "Checks: SKIPPED $folder has no repo guide (run /onboard-repo $folder)" }
$guideText = Get-Content -LiteralPath $guide -Raw
$hasSuite = $guideText -match '(?m)^\s*##\s+Regression tests\s*$'
$hasUi = $guideText -match '(?m)^\s*##\s+UI checks\s*$'
if (-not $hasSuite -and -not $hasUi) { Done "Checks: SKIPPED $folder's guide has no Regression tests or UI checks table (run /cover <product> to add a suite)" }
$hasInstall = $guideText -match '(?m)^\s*\|\s*Install\s*\|\s*`?[^<|`\s]'

$id = Split-Path $pr -Leaf
$wtRoot = Join-Path $ws ".worktrees"
$made = New-Object System.Collections.ArrayList

function New-PrWorktree([string]$Name, [string]$Commit) {
    $path = Join-Path (Join-Path $wtRoot $Name) $folder
    if (Test-Path -LiteralPath $path) { Remove-PrWorktree $path }
    New-Item -ItemType Directory -Path (Split-Path $path -Parent) -Force | Out-Null
    $r = Invoke-PrGit @("-C", $repo, "worktree", "add", "--detach", $path, $Commit)
    if ($r.Code -ne 0) { return $null }
    [void]$script:made.Add($path)
    # Dependencies: Install wins (Test-Suite runs it); otherwise borrow the repo folder's node_modules.
    $own = Join-Path $repo "node_modules"
    if (-not $hasInstall -and (Test-Path -LiteralPath $own) -and -not (Test-Path -LiteralPath (Join-Path $path "node_modules"))) {
        $type = if ($env:OS -eq 'Windows_NT') { 'Junction' } else { 'SymbolicLink' }
        try { New-Item -ItemType $type -Path (Join-Path $path "node_modules") -Target $own | Out-Null } catch {}
    }
    return $path
}
function Remove-PrWorktree([string]$Path) {
    $link = Join-Path $Path "node_modules"
    $item = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
    # Delete the link itself, never what it points at.
    if ($item -and $item.LinkType) { try { [System.IO.Directory]::Delete($link, $false) } catch { try { $item.Delete() } catch {} } }
    [void](Invoke-PrGit @("-C", $repo, "worktree", "remove", "--force", $Path))
    if (Test-Path -LiteralPath $Path) { Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction SilentlyContinue }
    [void](Invoke-PrGit @("-C", $repo, "worktree", "prune"))
}

$suiteScript = Join-Path $PSScriptRoot "Test-Suite.ps1"
$uiScript = Join-Path (Split-Path $PSScriptRoot -Parent) "ui/Test-Ui.ps1"
$testsLine = "Tests: SKIPPED no Regression tests table in $folder's guide"
$uiLine = "UI: SKIPPED no UI checks table in $folder's guide"
try {
    $wt = New-PrWorktree $id $src
    if (-not $wt) { Done "Checks: SKIPPED git could not make a worktree of $src (fetch the PR again with /pr-review <link> again)" }

    if ($hasSuite) {
        $out = & $suiteScript -WorkFolder $pr -Repo $wt -Guide $guide -Name after -Base $mb -TimeoutSeconds $TimeoutSeconds
        $testsLine = Get-Last $out 'Tests:'
        if ($testsLine -match '^Tests: FAIL') {
            # Were these failing on the base already? Run the base once, then the PR again (it reads results-before).
            $bwt = New-PrWorktree "$id-base" $mb
            if ($bwt) {
                $null = & $suiteScript -WorkFolder $pr -Repo $bwt -Guide $guide -Name before -TimeoutSeconds $TimeoutSeconds
                $out = & $suiteScript -WorkFolder $pr -Repo $wt -Guide $guide -Name after -Base $mb -TimeoutSeconds $TimeoutSeconds
                $testsLine = Get-Last $out 'Tests:'
            }
        }
    }
    if ($hasUi -and (Test-Path -LiteralPath $uiScript)) {
        $out = & $uiScript -WorkFolder $pr -Repo $wt -Guide $guide -Name after -Base $mb
        $uiLine = Get-Last $out 'UI:'
    }
} finally {
    foreach ($p in @($made)) { Remove-PrWorktree $p }
    foreach ($n in @($id, "$id-base")) {
        $d = Join-Path $wtRoot $n
        if ((Test-Path -LiteralPath $d) -and -not (Get-ChildItem -LiteralPath $d -Force)) { Remove-Item -LiteralPath $d -Force }
    }
}

Write-Output $testsLine
Write-Output $uiLine
$lines = @($testsLine, $uiLine)
if ($lines | Where-Object { $_ -match '^(Tests|UI): FAIL' }) { Done ("Checks: FAIL " + (($lines | Where-Object { $_ -match ': FAIL' } | ForEach-Object { ($_ -split ':')[0] }) -join ' and ') + " failed on the PR's commit") }
if ($lines | Where-Object { $_ -match '^(Tests|UI): PASS' }) { Done "Checks: PASS on the PR's commit $($src.Substring(0, 7))" }
Done "Checks: SKIPPED nothing could run (see the Tests and UI lines)"
