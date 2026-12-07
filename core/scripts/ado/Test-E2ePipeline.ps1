<#
.SYNOPSIS
  Self-test for New-E2ePipeline.ps1: cloud, Azure DevOps Server (https and ssh), a connection match, GitHub, pools.
  Uses temp git repos and a temp config; calls no ADO.
  Run: pwsh -NoProfile -File core/scripts/ado/Test-E2ePipeline.ps1   (also works in Windows PowerShell 5.1)
#>
$ErrorActionPreference = "Stop"

$failed = 0
function Check([string]$Name, [bool]$Ok, [string]$Detail = "") {
    if ($Ok) { Write-Output "ok   $Name" } else { Write-Output "FAIL $Name $Detail"; $script:failed++ }
}

$ps = (Get-Process -Id $PID).Path
$script = Join-Path $PSScriptRoot "New-E2ePipeline.ps1"
$tmp = Join-Path ([IO.Path]::GetTempPath()) ("e2e-pipeline-" + [guid]::NewGuid().ToString("N").Substring(0, 8))
New-Item -ItemType Directory -Path $tmp | Out-Null
function Write-Text([string]$Path, [string]$Text) { [IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false))) }

function New-Repo([string]$Name, [string]$Origin) {
    $p = Join-Path $tmp $Name
    New-Item -ItemType Directory -Path $p | Out-Null
    $ErrorActionPreference = "Continue"
    & git -C $p init -q 2>&1 | Out-Null
    if ($Origin) { & git -C $p remote add origin $Origin 2>&1 | Out-Null }
    return $p
}
function Run([string[]]$Arguments) {
    $ErrorActionPreference = "Continue"   # Windows PowerShell 5.1 turns a child's stderr into errors
    $out = & $ps -NoProfile -ExecutionPolicy Bypass -File $script @Arguments 2>&1 | Out-String
    return @{ Out = $out; Code = $LASTEXITCODE }
}

$noCfg = Join-Path $tmp "missing.json"
$cfg = Join-Path $tmp "config.json"
Write-Text $cfg @'
{
  "agentPool": "Build Agents",
  "connections": {
    "main": { "serverUrl": "https://tfs.corp.test/tfs", "collection": "DefaultCollection", "project": "Portal", "agentPool": "Portal Pool" },
    "odd":  { "serverUrl": "https://code.corp.test", "collection": "Coll" }
  }
}
'@

try {
    # Cloud, no config: Microsoft-hosted, values filled.
    $r = New-Repo "cloud" "https://dev.azure.com/example/Portal/_git/portal-ui"
    $res = Run @("-Repo", $r, "-Check", "-ConfigPath", $noCfg)
    Check "cloud check says cloud" ($res.Out -match "Host\s+: cloud") $res.Out
    Check "cloud check: Microsoft-hosted" ($res.Out -match "Microsoft-hosted") $res.Out
    $res = Run @("-Repo", $r, "-ConfigPath", $noCfg, "-Install", "npm ci", "-Command", "npm run e2e --", "-Folder", "tests/e2e/")
    $f = Join-Path $r "azure-pipelines-e2e.yml"
    Check "cloud writes the file" (Test-Path $f) $res.Out
    $y = Get-Content $f -Raw
    Check "cloud keeps vmImage" ($y -match "vmImage: ubuntu-latest") $y
    Check "cloud keeps --with-deps" ($y -match "browserInstall: 'npx playwright install --with-deps chromium'")
    Check "testCommand filled" ($y -match "testCommand: 'npm run e2e --'")
    Check "testFolder filled, no trailing slash" ($y -match "testFolder: 'tests/e2e'")
    Check "last line is the file" (($res.Out.Trim() -split "\r?\n")[-1].Trim() -eq (Resolve-Path $f).Path) $res.Out

    # visualstudio.com over ssh is cloud too.
    $r = New-Repo "vs" "git@ssh.dev.azure.com:v3/example/Portal/portal-ui"
    $res = Run @("-Repo", $r, "-Check", "-ConfigPath", $noCfg)
    Check "ssh.dev.azure.com is cloud" ($res.Out -match "Host\s+: cloud") $res.Out
    $r = New-Repo "vs2" "https://example.visualstudio.com/Portal/_git/portal-ui"
    $res = Run @("-Repo", $r, "-Check", "-ConfigPath", $noCfg)
    Check "visualstudio.com is cloud" ($res.Out -match "Host\s+: cloud") $res.Out

    # Azure DevOps Server, no config: self-hosted Default, no --with-deps.
    $r = New-Repo "server" "https://tfs.other.test/tfs/DefaultCollection/Portal/_git/portal-ui"
    $res = Run @("-Repo", $r, "-ConfigPath", $noCfg)
    $y = Get-Content (Join-Path $r "azure-pipelines-e2e.yml") -Raw
    Check "server: pool Default" ($y -match "(?m)^  name: 'Default'\r?$") $y
    Check "server: no vmImage" ($y -notmatch "vmImage") $y
    Check "server: hint comment removed" ($y -notmatch "Replace the line above") $y
    Check "server: browser install without --with-deps" ($y -match "browserInstall: 'npx playwright install chromium'") $y
    Check "server: no bash copy step" ($y -notmatch "mkdir -p") $y

    # Server over ssh.
    $r = New-Repo "server-ssh" "ssh://tfs.other.test:22/tfs/DefaultCollection/Portal/_git/portal-ui"
    $res = Run @("-Repo", $r, "-Check", "-ConfigPath", $noCfg)
    Check "server ssh is server" ($res.Out -match "Host\s+: server") $res.Out

    # Server with config: the connection's agentPool wins.
    $r = New-Repo "server-cfg" "https://tfs.corp.test/tfs/DefaultCollection/Portal/_git/portal-ui"
    $res = Run @("-Repo", $r, "-Check", "-ConfigPath", $cfg)
    Check "connection agentPool used" ($res.Out -match "self-hosted 'Portal Pool'") $res.Out

    # A server URL without /_git/ that matches a connection is server; its connection has no pool, so the top level.
    $r = New-Repo "server-odd" "https://code.corp.test/Coll/Portal/portal-ui"
    $res = Run @("-Repo", $r, "-Check", "-ConfigPath", $cfg)
    Check "connection match is server" ($res.Out -match "Host\s+: server") $res.Out
    Check "top-level agentPool used" ($res.Out -match "self-hosted 'Build Agents'") $res.Out

    # Quotes in a pool name are escaped for YAML.
    $cfg2 = Join-Path $tmp "config2.json"
    Write-Text $cfg2 '{ "agentPool": "Alexis''s pool", "connections": { "main": { "serverUrl": "https://x.test/tfs", "collection": "C" } } }'
    $r = New-Repo "quote" "https://dev.azure.com/example/Portal/_git/q"
    $res = Run @("-Repo", $r, "-ConfigPath", $cfg2)
    $y = Get-Content (Join-Path $r "azure-pipelines-e2e.yml") -Raw
    Check "cloud with agentPool uses it, quoted" ($y -match "name: 'Alexis''s pool'") $y

    # GitHub: nothing written.
    $r = New-Repo "github" "https://github.com/example/portal-ui.git"
    $res = Run @("-Repo", $r, "-Check", "-ConfigPath", $noCfg)
    Check "github check: no pipeline" ($res.Out -match "Pipeline: no") $res.Out
    $res = Run @("-Repo", $r, "-ConfigPath", $noCfg)
    Check "github: SKIP" ($res.Out -match "SKIP:") $res.Out
    Check "github: nothing written" (-not (Test-Path (Join-Path $r "azure-pipelines-e2e.yml")))

    # No remote.
    $r = New-Repo "local" ""
    $res = Run @("-Repo", $r, "-ConfigPath", $noCfg)
    Check "no remote: SKIP" ($res.Out -match "SKIP:") $res.Out

    # Empty install.
    $r = New-Repo "noinstall" "https://dev.azure.com/example/Portal/_git/n"
    $res = Run @("-Repo", $r, "-ConfigPath", $noCfg, "-Install", " ")
    $y = Get-Content (Join-Path $r "azure-pipelines-e2e.yml") -Raw
    Check "empty install becomes an echo" ($y -match "installCommand: 'echo No install step'") $y
}
finally {
    Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}

if ($failed) { Write-Output "RESULT: FAIL ($failed)"; exit 1 }
Write-Output "RESULT: PASS"
