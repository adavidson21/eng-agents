<#
.SYNOPSIS
    Self-test for Invoke-ReleaseChecks.ps1 with no Playwright: a scratch workspace, two repos with a main branch and a
    release branch, and the fake runner from Test-SuiteScript.ps1.
#>
$ErrorActionPreference = "Stop"
$script = Join-Path $PSScriptRoot "Invoke-ReleaseChecks.ps1"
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

$root = Join-Path ([IO.Path]::GetTempPath()) ("rcchecks-test-" + [guid]::NewGuid().ToString("N").Substring(0, 8))
New-Item -ItemType Directory -Path $root | Out-Null
function New-Repo([string]$Name, [object[]]$MainTests, [object[]]$ReleaseTests, [string]$ReleaseExit) {
    $repo = Join-Path $root $Name
    New-Item -ItemType Directory -Path (Join-Path $repo "e2e") -Force | Out-Null
    & git -C $repo init -q -b main 2>$null
    Set-Content -LiteralPath (Join-Path $repo "fake.mjs") -Value @'
import fs from "node:fs";
fs.copyFileSync("report.json", process.env.PLAYWRIGHT_JSON_OUTPUT_NAME);
process.exit(Number(fs.readFileSync("exit.txt", "utf8").trim()) || 0);
'@
    Set-Content -LiteralPath (Join-Path $repo "AGENTS.md") -Value "# $Name`n`n## Regression tests`n`n| Field | Value |`n|---|---|`n| Command | ``node fake.mjs`` |`n| Runner | playwright |`n| Folder | ``e2e/`` |`n"
    Set-Content -LiteralPath (Join-Path $repo "e2e/a.spec.ts") -Value "// a"
    Set-Content -LiteralPath (Join-Path $repo "exit.txt") -Value "0"
    Set-Content -LiteralPath (Join-Path $repo "report.json") -Value (Report $MainTests)
    $null = Commit $repo base
    & git -C $repo checkout -q -b release/12-10 2>$null
    Set-Content -LiteralPath (Join-Path $repo "exit.txt") -Value $ReleaseExit
    Set-Content -LiteralPath (Join-Path $repo "report.json") -Value (Report $ReleaseTests)
    $null = Commit $repo release
    & git -C $repo checkout -q main 2>$null
    return $repo
}
try {
    $ok = @{ t = 'submits a claim [FLOW-1]'; s = 'expected' }
    $ui = New-Repo "claims-ui" @($ok, @{ t = 'approves [FLOW-3]'; s = 'expected' }) @($ok, @{ t = 'approves [FLOW-3]'; s = 'unexpected' }) "1"
    # Two tests on main: Windows PowerShell 5.1's ConvertTo-Json flattens a one-test fake report (the fixture, not the script).
    $api = New-Repo "claims-api" @(@{ t = 'lists [FLOW-2]'; s = 'expected' }, @{ t = 'health'; s = 'expected' }) @(@{ t = 'lists [FLOW-2]'; s = 'expected' }, @{ t = 'approves amount [FLOW-3]'; s = 'expected' }) "0"

    Push-Location $root
    try { $r = & $script -Folder ".work/validate-claims-1" -Repos "claims-ui,claims-api" -Ref "release/12-10" -NoFetch } finally { Pop-Location }
    $all = @($r) -join "`n"
    Check "a release regression fails the release and names the repo" ((Last $r) -eq "Release: FAIL in claims-ui at release/12-10") (Last $r)
    Check "each repo gets a line" ($all -match "claims-ui: Checks: FAIL" -and $all -match "claims-api: Checks: PASS on the release commit") $all
    $j = Get-Content -LiteralPath (Join-Path $root ".work/validate-claims-1/tests/results-after.json") -Raw | ConvertFrom-Json
    $f3 = @($j.flows | Where-Object { $_.id -eq 'FLOW-3' })[0]
    Check "flows merge across repos, worst wins" (@($j.flows).Count -eq 3 -and $f3.status -eq 'fail' -and $f3.repo -eq 'claims-ui') ($j.flows | ConvertTo-Json -Compress)
    Check "failures name their repo and error" (@($j.failures)[0].repo -eq 'claims-ui' -and @($j.failures)[0].error -eq 'boom' -and @($j.failures)[0].title -match 'FLOW-3') ($j.failures | ConvertTo-Json -Compress)
    $md = Get-Content -LiteralPath (Join-Path $root ".work/validate-claims-1/checks.md") -Raw
    Check "checks.md ends with the Release line" ($md -match "(?m)^Release: FAIL in claims-ui at release/12-10\s*$") $md
    Check "checkouts are untouched" ((& git -C $ui rev-parse --abbrev-ref HEAD).Trim() -eq 'main' -and -not (Test-Path (Join-Path $root ".worktrees/claims-ui"))) (& git -C $ui rev-parse --abbrev-ref HEAD)

    Push-Location $root
    try { $r = & $script -Folder ".work/validate-claims-2" -Repos "claims-api" -NoFetch } finally { Pop-Location }
    Check "no branch: the default branch" ((Last $r) -eq "Release: PASS 1 repo at the default branch") (@($r) -join ' | ')

    Push-Location $root
    try { $r = & $script -Folder ".work/validate-claims-3" -Repos "claims-api,nope" -Ref "release/9-9" -NoFetch } finally { Pop-Location }
    Check "a missing branch or repo is skipped, never failed" ((Last $r) -match '^Release: SKIPPED' -and (@($r) -join ' ') -match 'has no branch release/9-9' -and (@($r) -join ' ') -match 'nope is not a git repo') (@($r) -join ' | ')

    Push-Location $root
    try { $r = & $script -Folder ".work/validate-claims-4" -Repos "claims-api" -Ref "x;rm" -NoFetch } finally { Pop-Location }
    Check "a bad branch name is refused" ((Last $r) -match "^Release: SKIPPED 'x;rm' is not a branch name") (Last $r)
} finally {
    Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
}
if ($fails) { Write-Output "$fails release checks script check(s) failed."; exit 1 }
Write-Output "All release checks script checks passed."
