<#
.SYNOPSIS
    Writes a repo's azure-pipelines-e2e.yml from the Tandem template, for Azure DevOps Services or Server.

.DESCRIPTION
    Reads the repo's git remote to tell where it is hosted:
      cloud   dev.azure.com or *.visualstudio.com (Azure DevOps Services)
      server  any other URL with /_git/ in it, or one that matches a connection in config.json
              (Azure DevOps Server, on-prem)
      none    anything else (GitHub, no remote): nothing is written
    Then fills the template (templates/azure-pipelines-e2e.yml):
      - installCommand, testCommand, testFolder from -Install, -Command, -Folder
        (the repo guide's Regression tests table)
      - pool: on server, a self-hosted pool: agentPool from config.json (the repo's connection, else the
        top level), else Default. On cloud, Microsoft-hosted ubuntu-latest unless agentPool is set.
      - with a self-hosted pool, the browser install drops --with-deps (it needs root on Linux agents)

    -Check prints Host, Pool and Pipeline lines and writes nothing.
    Otherwise the LAST line of output is the file written, or a line starting "SKIP:".

.EXAMPLE
    .\New-E2ePipeline.ps1 -Repo portal-ui -Check

.EXAMPLE
    .\New-E2ePipeline.ps1 -Repo portal-ui -Install "npm ci" -Command "npx playwright test" -Folder "e2e"
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Repo,
    [string]$Install = "npm ci",
    [string]$Command = "npx playwright test",
    [string]$Folder = "e2e",
    [string]$Out = "",
    [switch]$Check,
    [string]$ConfigPath = (Join-Path $(if ($env:USERPROFILE) { $env:USERPROFILE } else { $HOME }) ".config/eng-agents/config.json"),
    [string]$Template = ""
)
$ErrorActionPreference = "Stop"
# Windows PowerShell 5.1 has no $PSScriptRoot in param defaults, so the default is set here.
if (-not $Template) { $Template = Join-Path $PSScriptRoot "../../templates/azure-pipelines-e2e.yml" }
. (Join-Path $PSScriptRoot "AdoConnection.ps1")

if (-not (Test-Path $Repo -PathType Container)) { throw "Repo folder not found: $Repo" }

# ---- where is it hosted
$url = Get-AdoRemoteUrl $Repo
$cfg = $null
if (Test-Path $ConfigPath) { try { $cfg = Read-AdoConfig $ConfigPath } catch { $cfg = $null } }

$kind = "none"
if ($url) {
    $key = ConvertTo-AdoUrlKey $url
    if ($key -match "^([^/]*\.)?(dev\.azure\.com|visualstudio\.com)/") { $kind = "cloud" }
    elseif ($key -match "/_git/") { $kind = "server" }
    elseif ($cfg) {
        $m = Find-AdoUrlMapping $cfg $url
        if ($m -and $m.Name) { $kind = "server" }
    }
}

# ---- which pool
$pool = $null
if ($cfg) {
    $conn = $null
    try { $conn = Resolve-AdoConnection $cfg $Repo } catch { $conn = $null }
    if ($conn) { $pool = Get-AdoProp $cfg.Connections[$conn.Name] "agentPool" }
    if (-not $pool) { $pool = Get-AdoProp $cfg.Config "agentPool" }
}
if (-not $pool -and $kind -eq "server") { $pool = "Default" }
$poolText = if ($pool) { "self-hosted '$pool'" } else { "Microsoft-hosted ubuntu-latest" }

if ($Check) {
    Write-Output "Host    : $kind$(if ($url) { " ($url)" } else { ' (no origin remote)' })"
    if ($kind -eq "none") { Write-Output "Pipeline: no (not an Azure DevOps remote)" }
    else {
        Write-Output "Pool    : $poolText"
        Write-Output "Pipeline: yes"
    }
    exit 0
}

if ($kind -eq "none") {
    Write-Output "SKIP: $(if ($url) { $url } else { 'the repo has no origin remote, which' }) is not an Azure DevOps remote. Nothing written."
    exit 0
}

# ---- fill the template
if (-not (Test-Path $Template)) { throw "Template not found: $Template" }
$text = [IO.File]::ReadAllText((Resolve-Path $Template).Path)
$q = { param([string]$v) "'" + $v.Replace("'", "''") + "'" }
if (-not $Install.Trim()) { $Install = "echo No install step" }

function Set-Var([string]$Text, [string]$Name, [string]$Value) {
    $rx = "(?m)^(\s*" + [regex]::Escape($Name) + ":\s*)'[^'\r\n]*'"
    if ($Text -notmatch $rx) { throw "The template has no '$Name' variable." }
    return [regex]::Replace($Text, $rx, { param($m) $m.Groups[1].Value + $Value }, 1)
}
$text = Set-Var $text "installCommand" (& $q $Install)
$text = Set-Var $text "testCommand" (& $q $Command)
$text = Set-Var $text "testFolder" (& $q $Folder.Trim().TrimEnd('/', '\'))

if ($pool) {
    $rx = "(?m)^(\s*)vmImage:[^\r\n]*(\r?\n\s*#[^\r\n]*)?"
    if ($text -notmatch $rx) { throw "The template has no 'vmImage:' pool line." }
    $text = [regex]::Replace($text, $rx, { param($m) $m.Groups[1].Value + "name: " + (& $q $pool) }, 1)
    $text = [regex]::Replace($text, "(?m)^(\s*browserInstall:\s*'[^'\r\n]*?) --with-deps", '$1', 1)
}

if (-not $Out) { $Out = Join-Path $Repo "azure-pipelines-e2e.yml" }
Write-AdoUtf8 $Out $text
Write-Output "Host: $kind. Pool: $poolText."
Write-Output (Resolve-Path $Out).Path
