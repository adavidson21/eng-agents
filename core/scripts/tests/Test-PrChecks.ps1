<#
.SYNOPSIS
    Self-test for Invoke-PrChecks.ps1 with no Playwright: a scratch workspace, a repo with a base and a PR commit,
    a context.md like Get-PullRequest.ps1 writes, and the fake runner from Test-SuiteScript.ps1.
#>
$ErrorActionPreference = "Stop"
$script = Join-Path $PSScriptRoot "Invoke-PrChecks.ps1"
$fails = 0
function Check([string]$Name, [bool]$Ok, [string]$Got) {
    if ($Ok) { Write-Output "ok   $Name" } else { Write-Output "FAIL $Name (got: $Got)"; $script:fails++ }
}
function Last($Lines) { return "$(@($Lines)[-1])" }
function Commit([string]$Repo, [string]$Msg) {
    & git -C $Repo add -A
    & git -C $Repo -c user.email=t@t -c user.name=t commit -qm $Msg
    return (& git -C $Repo rev-parse HEAD).Trim()
}
function Report([object[]]$Tests) {
    $specs = @($Tests | ForEach-Object {
        $r = @{ status = 'passed' }
        if ($_.s -ne 'expected') { $r = @{ status = 'failed'; error = @{ message = 'boom' } } }
        @{ title = $_.t; tests = @(@{ status = $_.s; results = @($r) }) }
    })
    return (@{ suites = @(@{ title = 'orders.spec.ts'; file = 'orders.spec.ts'; specs = $specs; suites = @() }) } | ConvertTo-Json -Depth 12)
}

if (-not (Get-Command node -ErrorAction SilentlyContinue)) { Write-Output "Node is not installed: skipped."; exit 0 }

$root = Join-Path ([IO.Path]::GetTempPath()) ("prchecks-test-" + [guid]::NewGuid().ToString("N").Substring(0, 8))
New-Item -ItemType Directory -Path $root | Out-Null
try {
    $repo = Join-Path $root "portal-ui"
    New-Item -ItemType Directory -Path (Join-Path $repo "e2e") -Force | Out-Null
    & git -C $repo init -q 2>$null
    Set-Content -LiteralPath (Join-Path $repo ".gitignore") -Value "node_modules/"
    Set-Content -LiteralPath (Join-Path $repo "fake.mjs") -Value @'
import fs from "node:fs";
fs.copyFileSync("report.json", process.env.PLAYWRIGHT_JSON_OUTPUT_NAME);
process.exit(Number(fs.readFileSync("exit.txt", "utf8").trim()) || 0);
'@
    Set-Content -LiteralPath (Join-Path $repo "AGENTS.md") -Value "# portal-ui`n`n## Regression tests`n`n| Field | Value |`n|---|---|`n| Command | ``node fake.mjs`` |`n| Runner | playwright |`n| Folder | ``e2e/`` |`n"
    Set-Content -LiteralPath (Join-Path $repo "e2e/orders.spec.ts") -Value "// old"
    Set-Content -LiteralPath (Join-Path $repo "exit.txt") -Value "1"
    Set-Content -LiteralPath (Join-Path $repo "report.json") -Value (Report @(@{ t = 'lists orders [FLOW-1]'; s = 'expected' }, @{ t = 'exports csv [FLOW-2]'; s = 'unexpected' }))
    $base = Commit $repo base
    # The repo's own packages, which the worktree borrows and must never delete.
    New-Item -ItemType Directory -Path (Join-Path $repo "node_modules/pkg") -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $repo "node_modules/pkg/keep.txt") -Value "keep"

    # The PR: a new flow test; the csv failure was already on the base.
    Set-Content -LiteralPath (Join-Path $repo "e2e/refund.spec.ts") -Value "// new"
    Set-Content -LiteralPath (Join-Path $repo "report.json") -Value (Report @(@{ t = 'lists orders [FLOW-1]'; s = 'expected' }, @{ t = 'exports csv [FLOW-2]'; s = 'unexpected' }, @{ t = 'refunds with a reason [FLOW-3]'; s = 'expected' }))
    $src = Commit $repo pr
    & git -C $repo checkout -q $base 2>$null

    $pr = Join-Path $root ".work/pr-77"
    New-Item -ItemType Directory -Path $pr -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $pr "context.md") -Value "# Pull request 77: Refund reason`n`n- Repo: Portal (folder ``portal-ui``)`n- Source commit: $src`n- Merge base: $base`n"

    Push-Location $root
    try { $r = & $script -PrFolder ".work/pr-77" } finally { Pop-Location }
    Check "a failure already on the base does not fail the PR" ((Last $r) -match "^Checks: PASS on the PR's commit $($src.Substring(0, 7))") (Last $r)
    Check "the Tests line names the flows" ((@($r) -join "`n") -match "Tests: PASS 2 passed, 1 failing before this change, 3 flows \(failing: FLOW-2\)") (@($r) -join ' | ')
    $a = Get-Content -LiteralPath (Join-Path $pr "tests/results-after.json") -Raw | ConvertFrom-Json
    Check "results land in the PR folder with flows" (@($a.flows).Count -eq 3 -and (Test-Path (Join-Path $pr "tests/results-before.json"))) ($a | ConvertTo-Json -Compress -Depth 4)
    Check "worktrees are removed" (-not (Test-Path (Join-Path $root ".worktrees/pr-77")) -and -not (Test-Path (Join-Path $root ".worktrees/pr-77-base")) -and -not ((& git -C $repo worktree list) -match 'pr-77')) ((& git -C $repo worktree list) -join ' | ')
    Check "the repo's own node_modules are untouched" (Test-Path (Join-Path $repo "node_modules/pkg/keep.txt")) "missing"
    Check "your checkout is untouched" ((& git -C $repo rev-parse HEAD).Trim() -eq $base) (& git -C $repo rev-parse HEAD)

    # A real regression: a test that passed on the base fails on the PR.
    & git -C $repo checkout -q $src 2>$null
    Set-Content -LiteralPath (Join-Path $repo "report.json") -Value (Report @(@{ t = 'lists orders [FLOW-1]'; s = 'unexpected' }, @{ t = 'exports csv [FLOW-2]'; s = 'unexpected' }))
    $src2 = Commit $repo pr2
    & git -C $repo checkout -q $base 2>$null
    Set-Content -LiteralPath (Join-Path $pr "context.md") -Value "# Pull request 77`n`n- Repo: Portal (folder ``portal-ui``)`n- Source commit: $src2`n- Merge base: $base`n"
    Push-Location $root
    try { $r = & $script -PrFolder ".work/pr-77" } finally { Pop-Location }
    Check "a regression fails the checks" ((Last $r) -eq "Checks: FAIL Tests failed on the PR's commit") (Last $r)
    Check "and names the broken flow" ((@($r) -join "`n") -match "failing: FLOW-1, FLOW-2") (@($r) -join ' | ')

    # No suite and no UI table: skipped, never failed.
    Set-Content -LiteralPath (Join-Path $repo "AGENTS.local.md") -Value "# portal-ui`n`n## Commands`n"
    Push-Location $root
    try { $r = & $script -PrFolder ".work/pr-77" } finally { Pop-Location }
    Check "no tables: skipped" ((Last $r) -match '^Checks: SKIPPED portal-ui''s guide has no Regression tests or UI checks table') (Last $r)

    Push-Location $root
    try { $r = & $script -PrFolder ".work/pr-missing" } finally { Pop-Location }
    Check "no PR folder: skipped" ((Last $r) -match '^Checks: SKIPPED no PR folder') (Last $r)
} finally {
    Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
}
if ($fails) { Write-Output "$fails PR checks script check(s) failed."; exit 1 }
Write-Output "All PR checks script checks passed."
