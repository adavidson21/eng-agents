<#
.SYNOPSIS
    Runs a release check for /validate: every repo of a product, at one branch, against the repo's own checks. The
    regression suite (with the acceptance flows it covers) and the UI checks, in throwaway worktrees.

.DESCRIPTION
    For each repo folder, from the workspace root:

    1. Fetches origin (skip with -NoFetch), then finds the commit to check: origin/<Ref>, else <Ref>, else (no -Ref)
       the default branch (origin/HEAD, main or master). The merge base is where that commit left the default branch.
    2. Writes <Folder>/<repo>/context.md in the shape Invoke-PrChecks.ps1 reads, and runs it. So the release gets
       everything a PR gets: a detached worktree (your checkout is never touched), node_modules borrowed or installed,
       failures already on the default branch not blamed on the release, UI checks, worktrees removed afterwards.
    3. Merges every repo's results into <Folder>/tests/results-after.json (flows worst-wins across repos; each
       failure names its repo), which Workshop's Ship check reads, and writes <Folder>/checks.md.

    Nothing is posted, pushed or merged. It runs the branch's code on this computer, like checking it out would.

    Prints one line per repo, then always ends with one line:
    "Release: PASS ...", "Release: FAIL ..." or "Release: SKIPPED <why>". It never fails the calling command (exit 0).

.EXAMPLE
    .\Invoke-ReleaseChecks.ps1 -Folder .work\validate-claims-portal-20261210-0902 -Repos claims-ui,claims-api -Ref release/12-10
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Folder,
    [Parameter(Mandatory = $true)][string[]]$Repos,
    [string]$Ref = "",
    [string]$Workspace = ".",
    [switch]$NoFetch,
    [int]$TimeoutSeconds = 1200
)

$ErrorActionPreference = "Stop"
function Done([string]$Line) { Write-Output $Line; exit 0 }
function Invoke-RcGit([string[]]$GitArgs) {
    $ErrorActionPreference = "Continue"
    $o = & git @GitArgs 2>&1 | Out-String
    return [pscustomobject]@{ Code = $LASTEXITCODE; Out = $o.Trim() }
}
function Get-Commit([string]$Repo, [string]$Name) {
    $r = Invoke-RcGit @("-C", $Repo, "rev-parse", "--verify", "--quiet", "$Name^{commit}")
    if ($r.Code -eq 0 -and $r.Out -match '^[0-9a-f]{40}$') { return $r.Out }
    return $null
}

if ($Ref -and ($Ref -notmatch '^[A-Za-z0-9._/-]{1,120}$' -or $Ref.Contains('..') -or $Ref.StartsWith('-'))) { Done "Release: SKIPPED '$Ref' is not a branch name" }
$ws = (Resolve-Path -LiteralPath $Workspace).Path
New-Item -ItemType Directory -Path $Folder -Force | Out-Null
$out = (Resolve-Path -LiteralPath $Folder).Path
$prChecks = Join-Path $PSScriptRoot "Invoke-PrChecks.ps1"
$list = @($Repos | ForEach-Object { "$_" -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
if (-not $list.Count) { Done "Release: SKIPPED no repos given" }

$rows = New-Object System.Collections.ArrayList
$flows = @{}
$rank = @{ pass = 0; flaky = 1; fail = 2 }
$failures = New-Object System.Collections.ArrayList
$flakyTests = New-Object System.Collections.ArrayList
$sum = @{ passed = 0; failed = 0; flaky = 0 }

foreach ($name in $list) {
    $leaf = ($name -replace '\\', '/').TrimEnd('/').Split('/')[-1]
    $at = if ($Ref) { $Ref } else { "the default branch" }
    if ($name -match '(^|[\\/])\.\.?([\\/]|$)') { [void]$rows.Add([pscustomobject]@{ repo = $name; ref = $at; commit = $null; checks = "Checks: SKIPPED the repo folder is not inside the workspace" }); continue }
    $repo = Join-Path $ws $name
    if (-not (Test-Path -LiteralPath (Join-Path $repo ".git"))) { [void]$rows.Add([pscustomobject]@{ repo = $name; ref = $at; commit = $null; checks = "Checks: SKIPPED $name is not a git repo in the workspace" }); continue }
    if (-not $NoFetch) { [void](Invoke-RcGit @("-C", $repo, "fetch", "--quiet", "origin")) }

    $base = $null
    $names = New-Object System.Collections.ArrayList
    $head = Invoke-RcGit @("-C", $repo, "symbolic-ref", "--quiet", "--short", "refs/remotes/origin/HEAD")
    if ($head.Code -eq 0 -and $head.Out -match '^[A-Za-z0-9._/-]+$') { [void]$names.Add($head.Out) }
    foreach ($n in @("origin/main", "origin/master", "main", "master")) { [void]$names.Add($n) }
    foreach ($b in $names) { if (-not $base) { $base = Get-Commit $repo $b } }
    $src = $null
    if ($Ref) { foreach ($c in @("origin/$Ref", $Ref)) { if (-not $src) { $src = Get-Commit $repo $c } } }
    else { $src = $base }
    if (-not $src) { [void]$rows.Add([pscustomobject]@{ repo = $name; ref = $at; commit = $null; checks = "Checks: SKIPPED $name has no branch $Ref" }); continue }
    $mb = $src
    if ($base) { $m = Invoke-RcGit @("-C", $repo, "merge-base", $base, $src); if ($m.Code -eq 0 -and $m.Out -match '^[0-9a-f]{40}$') { $mb = $m.Out } }

    $sub = Join-Path $out $leaf
    New-Item -ItemType Directory -Path $sub -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $sub "context.md") -Value "# Release check: $name at $at`n`n- Repo: $name (folder ``$name``)`n- Source commit: $src`n- Merge base: $mb`n"
    $lines = @(& $prChecks -PrFolder $sub -Workspace $ws -TimeoutSeconds $TimeoutSeconds)
    $checks = @($lines | Where-Object { "$_" -match '^Checks:' } | Select-Object -Last 1)
    $checks = if ($checks.Count) { "$($checks[0])" -replace "the PR's commit", "the release commit" } else { "Checks: SKIPPED no result line" }
    # A skip says why: the Tests line (and the UI line when there is no Tests reason).
    if ($checks -match '^Checks: SKIPPED nothing could run') {
        $why = @($lines | Where-Object { "$_" -match '^(Tests|UI): SKIPPED' } | ForEach-Object { "$_" })
        if ($why.Count) { $checks = "Checks: SKIPPED " + (($why | ForEach-Object { $_ -replace '^(Tests|UI): SKIPPED\s*', '$1: ' }) -join '; ') }
    }
    [void]$rows.Add([pscustomobject]@{ repo = $name; ref = $at; commit = $src; checks = $checks })

    $file = Join-Path $sub "tests/results-after.json"
    if (Test-Path -LiteralPath $file) {
        $j = Get-Content -LiteralPath $file -Raw | ConvertFrom-Json
        foreach ($k in @('passed', 'failed', 'flaky')) { if ($j.$k) { $sum[$k] += [int]$j.$k } }
        foreach ($f in @($j.flows)) {
            if (-not $f -or -not $f.id) { continue }
            $id = "$($f.id)".ToUpperInvariant()
            if (-not $flows.ContainsKey($id) -or $rank["$($f.status)"] -gt $rank["$($flows[$id].status)"]) { $flows[$id] = [pscustomobject]@{ id = $id; status = "$($f.status)"; tests = [int]$f.tests; repo = $name } }
        }
        foreach ($x in @($j.failures)) { if ($x) { [void]$failures.Add([pscustomobject]@{ repo = $name; file = $x.file; title = $x.title; error = $x.error }) } }
        foreach ($x in @($j.flakyTests)) { if ($x) { [void]$flakyTests.Add([pscustomobject]@{ repo = $name; file = $x.file; title = $x.title }) } }
    }
}

$bad = @($rows | Where-Object { $_.checks -match '^Checks: FAIL' })
$good = @($rows | Where-Object { $_.checks -match '^Checks: PASS' })
$where = if ($Ref) { $Ref } else { "the default branch" }
$release = if ($bad.Count) { "Release: FAIL in " + (($bad | ForEach-Object { $_.repo }) -join ', ') + " at $where" }
    elseif ($good.Count) { "Release: PASS " + $(if ($good.Count -eq 1) { "1 repo" } else { "$($good.Count) repos" }) + " at $where" + $(if ($good.Count -lt $rows.Count) { " ($($rows.Count - $good.Count) skipped)" } else { "" }) }
    else { "Release: SKIPPED nothing could run (see each repo's line)" }

$verdict = if ($bad.Count) { 'fail' } elseif ($good.Count) { 'pass' } else { 'skipped' }
$result = [ordered]@{
    at = (Get-Date).ToUniversalTime().ToString("o"); name = 'after'; verdict = $verdict; ref = $where
    passed = $sum.passed; failed = $sum.failed; flaky = $sum.flaky
    flows = @($flows.Values | Sort-Object { [int]($_.id -replace '\D', '') })
    failures = @($failures | Select-Object -First 40); flakyTests = @($flakyTests | Select-Object -First 40)
    repos = @($rows)
}
New-Item -ItemType Directory -Path (Join-Path $out "tests") -Force | Out-Null
$result | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $out "tests/results-after.json") -Encoding utf8
$md = @("# Release checks", "")
foreach ($r in $rows) { $md += "- $($r.repo) at $($r.ref)$(if ($r.commit) { " ($($r.commit.Substring(0, 7)))" }): $($r.checks)" }
$md += ""
$md += $release
Set-Content -LiteralPath (Join-Path $out "checks.md") -Value ($md -join "`n") -Encoding utf8

foreach ($r in $rows) { Write-Output "$($r.repo): $($r.checks)" }
Done $release
