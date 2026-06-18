#Requires -Version 7.0
<#
.SYNOPSIS
    AIOps Engineering Lab — Environment Readiness Validator & Provisioner (Windows 11).

.DESCRIPTION
    Validates that a participant workstation has all tools required for the
    "AIOps Engineering: Building Intelligent Operations at Scale" course
    (Python + Azure track). Prints a colourful readiness report, then — after
    explicit confirmation — provisions any missing components via winget / pip.

    Components checked:
      winget, Visual Studio Code (+ extensions), Git, Python 3.12, pip, uv,
      Azure CLI, Docker Desktop, Windows Terminal,
      Microsoft Agent Framework (core + azure-ai + devui).
      (REST API testing is provided by the REST Client VS Code extension.)

      Agent Framework is installed as the granular packages — NOT the
      `agent-framework` meta-package, whose core[all] extra is currently
      unsolvable (it pins a non-existent azure-search-documents build).

.NOTES
    MUST be run from an ELEVATED (Administrator) PowerShell 7+ terminal.
    Author: Course Delivery Team
.PARAMETER ReportOnly
    Only run validation and write the report; never install anything.
#>

[CmdletBinding()]
param(
    [switch]$ReportOnly
)

# ---------------------------------------------------------------------------
# Console / encoding setup (so box-drawing + glyphs render on Windows Terminal)
# ---------------------------------------------------------------------------
try {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    $OutputEncoding           = [System.Text.Encoding]::UTF8
} catch { }

$ErrorActionPreference = 'SilentlyContinue'

# Colour palette
$C = @{
    Brand   = 'Cyan'
    Brand2  = 'Magenta'
    OK      = 'Green'
    Warn    = 'Yellow'
    Bad     = 'Red'
    Dim     = 'DarkGray'
    Text    = 'Gray'
    Head    = 'White'
    Accent  = 'Blue'
}

# ===========================================================================
#  HELPER FUNCTIONS
# ===========================================================================

function Write-Banner {
    $art = @(
        '      ___    ____ ____            ',
        '     /   |  /  _// __ \ ____  _____',
        '    / /| |  / / / / / // __ \/ ___/',
        '   / ___ |_/ / / /_/ // /_/ (__  ) ',
        '  /_/  |_/___/ \____// .___/____/  ',
        '                    /_/            '
    )
    Write-Host ''
    foreach ($line in $art) { Write-Host $line -ForegroundColor $C.Brand }
    Write-Host '  ===============================================================' -ForegroundColor $C.Brand2
    Write-Host '   AIOps Engineering  |  Lab Environment Readiness Validator' -ForegroundColor $C.Head
    Write-Host '   Windows 11  -  Python + Azure track  -  Microsoft Agent Framework' -ForegroundColor $C.Dim
    Write-Host '  ===============================================================' -ForegroundColor $C.Brand2
    Write-Host ''
}

function Fmt {
    param([string]$Text, [int]$Width)
    if ($null -eq $Text) { $Text = '' }
    if ($Text.Length -gt $Width) { return ($Text.Substring(0, [Math]::Max(0,$Width - 1)) + '…') }
    return $Text.PadRight($Width)
}

# Column widths for the main report table
$wIdx = 3; $wName = 30; $wStat = 14; $wNote = 34

function New-Border {
    param([string]$L, [string]$M, [string]$R)
    return ($L + ('═' * ($wIdx + 2)) + $M + ('═' * ($wName + 2)) + $M + `
            ('═' * ($wStat + 2)) + $M + ('═' * ($wNote + 2)) + $R)
}

function Write-TableHeader {
    Write-Host ('  ' + (New-Border '╔' '╤' '╗')) -ForegroundColor $C.Dim
    Write-Host '  ║ ' -NoNewline -ForegroundColor $C.Dim
    Write-Host (Fmt '#'  $wIdx)  -NoNewline -ForegroundColor $C.Head
    Write-Host ' │ ' -NoNewline -ForegroundColor $C.Dim
    Write-Host (Fmt 'Component' $wName) -NoNewline -ForegroundColor $C.Head
    Write-Host ' │ ' -NoNewline -ForegroundColor $C.Dim
    Write-Host (Fmt 'Status' $wStat) -NoNewline -ForegroundColor $C.Head
    Write-Host ' │ ' -NoNewline -ForegroundColor $C.Dim
    Write-Host (Fmt 'Version / Note' $wNote) -NoNewline -ForegroundColor $C.Head
    Write-Host ' ║' -ForegroundColor $C.Dim
    Write-Host ('  ' + (New-Border '╠' '╪' '╣')) -ForegroundColor $C.Dim
}

function Write-TableRow {
    param([int]$Index, [string]$Name, [string]$Status, [string]$Note)
    switch ($Status) {
        'OK'      { $sym = '✓ INSTALLED'; $col = $C.OK   }
        'WARN'    { $sym = '⚠ REVIEW';    $col = $C.Warn }
        'MISSING' { $sym = '✗ MISSING';   $col = $C.Bad  }
        default   { $sym = $Status;       $col = $C.Text }
    }
    Write-Host '  ║ ' -NoNewline -ForegroundColor $C.Dim
    Write-Host (Fmt ([string]$Index) $wIdx) -NoNewline -ForegroundColor $C.Text
    Write-Host ' │ ' -NoNewline -ForegroundColor $C.Dim
    Write-Host (Fmt $Name $wName) -NoNewline -ForegroundColor $C.Text
    Write-Host ' │ ' -NoNewline -ForegroundColor $C.Dim
    Write-Host (Fmt $sym $wStat) -NoNewline -ForegroundColor $col
    Write-Host ' │ ' -NoNewline -ForegroundColor $C.Dim
    Write-Host (Fmt $Note $wNote) -NoNewline -ForegroundColor $C.Dim
    Write-Host ' ║' -ForegroundColor $C.Dim
}

function Write-TableFooter {
    Write-Host ('  ' + (New-Border '╚' '╧' '╝')) -ForegroundColor $C.Dim
}

function Write-Gauge {
    param([int]$Ready, [int]$Total)
    $pct = if ($Total -gt 0) { [int](($Ready / $Total) * 100) } else { 0 }
    $cells = 28
    $filled = [int]([Math]::Round(($pct / 100) * $cells))
    $bar = ('█' * $filled) + ('░' * ($cells - $filled))
    $col = if ($pct -ge 90) { $C.OK } elseif ($pct -ge 60) { $C.Warn } else { $C.Bad }
    Write-Host ''
    Write-Host '   READINESS  ' -NoNewline -ForegroundColor $C.Head
    Write-Host '[' -NoNewline -ForegroundColor $C.Dim
    Write-Host $bar -NoNewline -ForegroundColor $col
    Write-Host ']' -NoNewline -ForegroundColor $C.Dim
    Write-Host ("  {0,3}%   ({1}/{2} ready)" -f $pct, $Ready, $Total) -ForegroundColor $col
    Write-Host ''
}

function Write-Legend {
    Write-Host '  ┌─ Legend ───────────────────────────────────────────────┐' -ForegroundColor $C.Dim
    Write-Host '  │ ' -NoNewline -ForegroundColor $C.Dim
    Write-Host '✓ INSTALLED' -NoNewline -ForegroundColor $C.OK
    Write-Host '   ready    ' -NoNewline -ForegroundColor $C.Dim
    Write-Host '⚠ REVIEW' -NoNewline -ForegroundColor $C.Warn
    Write-Host '   needs attention   ' -NoNewline -ForegroundColor $C.Dim
    Write-Host '✗ MISSING' -NoNewline -ForegroundColor $C.Bad
    Write-Host '   not found │' -ForegroundColor $C.Dim
    Write-Host '  └────────────────────────────────────────────────────────┘' -ForegroundColor $C.Dim
}

function Write-Pipeline {
    # A small "diagram" of where each tool sits in the AIOps lab flow
    Write-Host ''
    Write-Host '  AIOps Lab Toolchain Flow' -ForegroundColor $C.Head
    Write-Host '  ─────────────────────────────────────────────────────────────' -ForegroundColor $C.Dim
    Write-Host '   [ VS Code + Extensions ]' -NoNewline -ForegroundColor $C.Accent
    Write-Host ' ─► ' -NoNewline -ForegroundColor $C.Dim
    Write-Host '[ Python 3.12 + uv/pip ]' -NoNewline -ForegroundColor $C.Brand
    Write-Host ' ─► ' -NoNewline -ForegroundColor $C.Dim
    Write-Host '[ Agent Framework ]' -ForegroundColor $C.Brand2
    Write-Host '            │                          │                      │' -ForegroundColor $C.Dim
    Write-Host '            ▼                          ▼                      ▼' -ForegroundColor $C.Dim
    Write-Host '   [ Git / DevUI ]         [ Azure CLI ─► Azure ]     [ Docker / REST Client ]' -ForegroundColor $C.Accent
    Write-Host '  ─────────────────────────────────────────────────────────────' -ForegroundColor $C.Dim
}

# ---------------------------------------------------------------------------
# Execution policy: make sure THIS process is allowed to run the script. We
# only ever relax the *Process* scope (in-memory, this window only) — never the
# user or machine policy — so nothing is changed permanently on the workstation.
# ---------------------------------------------------------------------------
function Initialize-ExecutionPolicy {
    $effective = Get-ExecutionPolicy
    if ($effective -in @('Restricted', 'AllSigned')) {
        try {
            Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force -ErrorAction Stop
            Write-Host "  ✓ Execution policy relaxed to 'Bypass' for this process (was '$effective')." -ForegroundColor $C.OK
        } catch {
            Write-Host "  ⚠ Execution policy is '$effective' and could not be relaxed for this process." -ForegroundColor $C.Warn
            Write-Host '    If the script will not start, launch it explicitly with:' -ForegroundColor $C.Warn
            Write-Host '      pwsh -ExecutionPolicy Bypass -File .\scripts\Validate-AIOps-Environment.ps1' -ForegroundColor $C.Warn
            Write-Host '    or use the bundled launcher:  run.cmd' -ForegroundColor $C.Warn
        }
    } else {
        Write-Host "  ✓ Execution policy OK for this process ('$effective')." -ForegroundColor $C.OK
    }
}

# ---------------------------------------------------------------------------
# Generic probes
# ---------------------------------------------------------------------------
function Test-Cmd { param([string]$Name) [bool](Get-Command $Name -ErrorAction SilentlyContinue) }

function Get-PipPackageVersion {
    param([string]$Package)
    $out = & python -m pip show $Package 2>$null
    if ($LASTEXITCODE -eq 0 -and $out) {
        $line = ($out | Select-String -Pattern '^Version:\s*(.+)$')
        if ($line) { return $line.Matches[0].Groups[1].Value.Trim() }
    }
    return $null
}

function Install-CodeExtension {
    # Installs a VS Code extension and VERIFIES by re-listing (case-insensitive),
    # because code.cmd exit codes are unreliable. Returns Ok + captured Output.
    param([string]$ExtId)
    $out = (& code --install-extension $ExtId --force 2>&1 | Out-String).Trim()
    # "built-in / cannot be downgraded / already installed" all mean it IS present.
    if ($out -match 'built-in|cannot be downgraded|already installed') {
        return [pscustomobject]@{ Ok = $true; Output = $out }
    }
    $now = (& code --list-extensions 2>$null)
    $ok  = @($now | Where-Object { $_ -ieq $ExtId }).Count -gt 0
    return [pscustomobject]@{ Ok = $ok; Output = $out }
}

function Get-VSCodeBuiltinExtensions {
    # Built-in / bundled extensions (GitHub Copilot & Copilot Chat became built-in
    # ~VS Code 1.116) are NOT returned by `code --list-extensions`. They live in the
    # app's resources\app\extensions folder. Resolve the install root several ways and
    # match by BOTH folder name (e.g. github.copilot-chat) and package.json publisher.name.
    $ids   = @()
    $roots = @()

    $cmd = (Get-Command code -ErrorAction SilentlyContinue).Source
    if ($cmd) {
        try {
            $li = Get-Item $cmd -ErrorAction SilentlyContinue
            if ($li -and $li.LinkTarget) { $cmd = $li.LinkTarget }   # resolve shim/symlink
        } catch { }
        try { $roots += (Split-Path (Split-Path $cmd -Parent) -Parent) } catch { }  # ...\bin\code.cmd -> root
    }
    # Standard install locations as fallbacks (user-scope and machine-scope)
    if ($env:LOCALAPPDATA)        { $roots += (Join-Path $env:LOCALAPPDATA 'Programs\Microsoft VS Code') }
    if ($env:ProgramFiles)        { $roots += (Join-Path $env:ProgramFiles 'Microsoft VS Code') }
    if (${env:ProgramFiles(x86)}) { $roots += (Join-Path ${env:ProgramFiles(x86)} 'Microsoft VS Code') }

    foreach ($root in ($roots | Where-Object { $_ } | Select-Object -Unique)) {
        $extDir = Join-Path $root 'resources\app\extensions'
        if (Test-Path $extDir) {
            Get-ChildItem -Path $extDir -Directory -ErrorAction SilentlyContinue | ForEach-Object {
                # 1) Folder name is usually the lowercase publisher.name (e.g. github.copilot-chat)
                $ids += $_.Name
                # 2) Authoritative: read publisher + name from package.json
                $pj = Join-Path $_.FullName 'package.json'
                if (Test-Path $pj) {
                    try {
                        $j = Get-Content $pj -Raw -ErrorAction Stop | ConvertFrom-Json
                        if ($j.publisher -and $j.name) { $ids += ('{0}.{1}' -f $j.publisher, $j.name) }
                    } catch { }
                }
            }
        }
    }
    return ($ids | Sort-Object -Unique)
}

# Extensions that ship INSIDE VS Code (bundled built-in) from v1.116 onward.
# They are not installed from the marketplace and are not returned by
# `code --list-extensions`, so presence is inferred from the VS Code version.
$builtinWithVSCode = @('GitHub.copilot', 'GitHub.copilot-chat')

function Test-ExtPresent {
    param([string]$ExtId)
    # 1) Present if user-installed or found on disk (merged into $installedExtensions).
    if (@($installedExtensions | Where-Object { $_ -ieq $ExtId }).Count -gt 0) { return $true }
    # 2) Present if it is a VS-Code-bundled extension and VS Code is recent enough.
    if ($bundlesCopilot -and ($builtinWithVSCode -icontains $ExtId)) { return $true }
    return $false
}

function Test-ExtBuiltin {
    param([string]$ExtId)
    if ($bundlesCopilot -and ($builtinWithVSCode -icontains $ExtId)) { return $true }
    if (@($builtinDiskSet | Where-Object { $_ -ieq $ExtId }).Count -gt 0) { return $true }
    return $false
}

# ===========================================================================
#  GUARD RAILS:  Admin + OS + PS version
# ===========================================================================

Clear-Host
Write-Banner

# --- Ensure THIS process can execute scripts (relaxes Process scope only) ---
Initialize-ExecutionPolicy

# --- Hard gate: Administrator required -------------------------------------
$principal = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
$isAdmin   = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    Write-Host ''
    Write-Host '  ╔══════════════════════════════════════════════════════════════╗' -ForegroundColor $C.Bad
    Write-Host '  ║                  ⚠  ELEVATION REQUIRED  ⚠                     ║' -ForegroundColor $C.Bad
    Write-Host '  ╠══════════════════════════════════════════════════════════════╣' -ForegroundColor $C.Bad
    Write-Host '  ║  This script installs system-wide software (Docker Desktop,   ║' -ForegroundColor $C.Warn
    Write-Host '  ║  Python, Azure CLI, ...) and MUST run as Administrator.        ║' -ForegroundColor $C.Warn
    Write-Host '  ║                                                                ║' -ForegroundColor $C.Warn
    Write-Host '  ║  ▶ Easiest: right-click  run.cmd  → Run as administrator.      ║' -ForegroundColor $C.Head
    Write-Host '  ║  ▶ Or: right-click "PowerShell 7 (pwsh)" → Run as admin, then  ║' -ForegroundColor $C.Head
    Write-Host '  ║       re-run:  .\scripts\Validate-AIOps-Environment.ps1       ║' -ForegroundColor $C.Head
    Write-Host '  ╚══════════════════════════════════════════════════════════════╝' -ForegroundColor $C.Bad
    Write-Host ''
    Write-Host '  Exiting — not running as Administrator.' -ForegroundColor $C.Bad
    Write-Host ''
    exit 1
}

Write-Host '  ✓ Administrator privileges detected.' -ForegroundColor $C.OK

# --- Soft checks: OS = Windows 11, PS 7+ -----------------------------------
$os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
$build = 0
if ($os) { [int]::TryParse($os.BuildNumber, [ref]$build) | Out-Null }
if ($build -ge 22000) {
    Write-Host "  ✓ Operating system: $($os.Caption) (build $build)." -ForegroundColor $C.OK
} else {
    Write-Host "  ⚠ This course targets Windows 11. Detected build: $build. Continuing anyway." -ForegroundColor $C.Warn
}

if ($PSVersionTable.PSVersion.Major -lt 7) {
    Write-Host '  ⚠ PowerShell 7+ recommended; you are on an older edition.' -ForegroundColor $C.Warn
} else {
    Write-Host "  ✓ PowerShell $($PSVersionTable.PSVersion) (Core)." -ForegroundColor $C.OK
}
Write-Host ''

# ===========================================================================
#  VALIDATION PASS
# ===========================================================================

Write-Host '  Scanning workstation for required components...' -ForegroundColor $C.Dim
Write-Host ''

$results = New-Object System.Collections.Generic.List[object]

function Add-Result {
    param([string]$Name, [string]$Status, [string]$Note,
          [string]$InstallMethod, [string]$InstallArg)
    $results.Add([pscustomobject]@{
        Name          = $Name
        Status        = $Status        # OK | WARN | MISSING
        Note          = $Note
        InstallMethod = $InstallMethod # winget | pip | manual | none
        InstallArg    = $InstallArg
    })
}

# ---------------------------------------------------------------------------
# Each check is a scriptblock returning a hashtable:
#   @{ Status='OK'|'WARN'|'MISSING'; Note=...; InstallMethod=...; InstallArg=... }
# The driver loop below prints a LIVE progress line for each, resolving the
# spinner to ✓ / ⚠ / ✗ the moment the probe completes.
# ---------------------------------------------------------------------------
$checks = @(
    @{ Name = 'winget (App Installer)'; Probe = {
        if (Test-Cmd 'winget') {
            @{ Status='OK'; Note=(& winget --version 2>$null); InstallMethod='none'; InstallArg='' }
        } else {
            @{ Status='MISSING'; Note='Install "App Installer" from MS Store'; InstallMethod='manual'; InstallArg='https://aka.ms/getwinget' }
        }
    }},
    @{ Name = 'Visual Studio Code'; Probe = {
        if (Test-Cmd 'code') {
            $cv = (& code --version 2>$null | Select-Object -First 1)
            @{ Status='OK'; Note="v$cv"; InstallMethod='winget'; InstallArg='Microsoft.VisualStudioCode' }
        } else {
            @{ Status='MISSING'; Note='Required IDE for all labs'; InstallMethod='winget'; InstallArg='Microsoft.VisualStudioCode' }
        }
    }},
    @{ Name = 'Git CLI'; Probe = {
        if (Test-Cmd 'git') {
            $gv = ((& git --version 2>$null) -replace 'git version ', '').Trim()
            @{ Status='OK'; Note="v$gv"; InstallMethod='winget'; InstallArg='Git.Git' }
        } else {
            @{ Status='MISSING'; Note='Needed for lab repo (DevOps/GitHub)'; InstallMethod='winget'; InstallArg='Git.Git' }
        }
    }},
    @{ Name = 'Python 3.12'; Probe = {
        $pyVer = $null
        if (Test-Cmd 'py') { $pyVer = (& py -3.12 --version 2>$null) }
        if (-not $pyVer -and (Test-Cmd 'python')) { $pyVer = (& python --version 2>$null) }
        if ($pyVer) {
            $verNum = ($pyVer -replace 'Python\s*', '').Trim()
            if ($verNum -like '3.12.*') {
                @{ Status='OK'; Note="v$verNum"; InstallMethod='winget'; InstallArg='Python.Python.3.12' }
            } else {
                @{ Status='WARN'; Note="Found v$verNum (course expects 3.12.x)"; InstallMethod='winget'; InstallArg='Python.Python.3.12' }
            }
        } else {
            @{ Status='MISSING'; Note='Primary language for all agent labs'; InstallMethod='winget'; InstallArg='Python.Python.3.12' }
        }
    }},
    @{ Name = 'pip (Python pkg mgr)'; Probe = {
        $pipVer = (& python -m pip --version 2>$null)
        if ($LASTEXITCODE -eq 0 -and $pipVer) {
            $pv = ($pipVer -split ' ')[1]
            @{ Status='OK'; Note="v$pv"; InstallMethod='pip-ensure'; InstallArg='' }
        } else {
            @{ Status='MISSING'; Note='Bootstrap via ensurepip'; InstallMethod='pip-ensure'; InstallArg='' }
        }
    }},
    @{ Name = 'uv (fast pkg mgr)'; Probe = {
        if (Test-Cmd 'uv') {
            $uvv = ((& uv --version 2>$null) -replace 'uv\s*', '').Trim()
            @{ Status='OK'; Note="v$uvv"; InstallMethod='pip'; InstallArg='uv' }
        } else {
            @{ Status='MISSING'; Note='Installed globally via pip'; InstallMethod='pip'; InstallArg='uv' }
        }
    }},
    @{ Name = 'Azure CLI'; Probe = {
        if (Test-Cmd 'az') {
            $azRaw = (& az version --output tsv 2>$null)
            $azv = if ($azRaw) { ($azRaw -split "`t")[0] } else { 'installed' }
            @{ Status='OK'; Note="v$azv"; InstallMethod='winget'; InstallArg='Microsoft.AzureCLI' }
        } else {
            @{ Status='MISSING'; Note='Provision/operate Azure resources'; InstallMethod='winget'; InstallArg='Microsoft.AzureCLI' }
        }
    }},
    @{ Name = 'Docker Desktop'; Probe = {
        if (Test-Cmd 'docker') {
            $dv = ((& docker --version 2>$null) -replace 'Docker version ', '').Split(',')[0]
            @{ Status='OK'; Note="v$dv"; InstallMethod='winget'; InstallArg='Docker.DockerDesktop' }
        } else {
            $dockerListed = (& winget list --id Docker.DockerDesktop -e 2>$null) -match 'Docker'
            if ($dockerListed) {
                @{ Status='WARN'; Note='Installed; CLI not on PATH (restart?)'; InstallMethod='winget'; InstallArg='Docker.DockerDesktop' }
            } else {
                @{ Status='MISSING'; Note='Container runtime for agent hosting'; InstallMethod='winget'; InstallArg='Docker.DockerDesktop' }
            }
        }
    }},
    @{ Name = 'Windows Terminal'; Probe = {
        if (Test-Cmd 'wt') {
            @{ Status='OK'; Note='installed'; InstallMethod='winget'; InstallArg='Microsoft.IntelligentTerminal' }
        } else {
            $wtListed = (& winget list --id Microsoft.IntelligentTerminal -e 2>$null) -match 'Terminal'
            if ($wtListed) {
                @{ Status='WARN'; Note='Installed; launcher not on PATH (restart?)'; InstallMethod='winget'; InstallArg='Microsoft.IntelligentTerminal' }
            } else {
                @{ Status='MISSING'; Note='Recommended terminal for the labs'; InstallMethod='winget'; InstallArg='Microsoft.IntelligentTerminal' }
            }
        }
    }},
    @{ Name = 'Agent Framework + Azure AI'; Probe = {
        # NOTE: we deliberately install the granular packages (core + azure-ai +
        # devui), NOT the `agent-framework` meta. The meta pulls core[all], whose
        # agent-framework-azure-ai-search dependency currently requires a
        # non-existent azure-search-documents build, making it unsolvable.
        $pkgList  = 'agent-framework-core agent-framework-azure-ai agent-framework-devui'
        $coreVer  = Get-PipPackageVersion 'agent-framework-core'
        $azVer    = Get-PipPackageVersion 'agent-framework-azure-ai'
        $devuiVer = Get-PipPackageVersion 'agent-framework-devui'
        $present  = @($coreVer, $azVer, $devuiVer | Where-Object { $_ }).Count
        if ($present -eq 3) {
            @{ Status='OK'; Note="core v$coreVer / azure-ai v$azVer / devui v$devuiVer"; InstallMethod='uv'; InstallArg=$pkgList }
        } elseif ($present -gt 0) {
            @{ Status='WARN'; Note="Partial ($present/3) — reinstall all"; InstallMethod='uv'; InstallArg=$pkgList }
        } else {
            @{ Status='MISSING'; Note='uv: core + azure-ai + devui'; InstallMethod='uv'; InstallArg=$pkgList }
        }
    }}
)

# --- Driver loop: live, one-line-per-component progress --------------------
$total = $checks.Count
$n = 0
foreach ($chk in $checks) {
    $n++
    # 1. Print the "checking" line WITHOUT a newline (in-progress state)
    Write-Host ("  [{0,2}/{1}] " -f $n, $total) -NoNewline -ForegroundColor $C.Dim
    Write-Host '⟳ ' -NoNewline -ForegroundColor $C.Warn
    Write-Host (Fmt ("Checking " + $chk.Name + " ...") 40) -NoNewline -ForegroundColor $C.Text

    # 2. Run the probe (this is where the real work / wait happens)
    $res = & $chk.Probe

    # 3. Resolve the line in place with the coloured result + short note
    switch ($res.Status) {
        'OK'      { Write-Host '✓ OK     ' -NoNewline -ForegroundColor $C.OK }
        'WARN'    { Write-Host '⚠ REVIEW ' -NoNewline -ForegroundColor $C.Warn }
        'MISSING' { Write-Host '✗ MISSING' -NoNewline -ForegroundColor $C.Bad }
        default   { Write-Host  $res.Status -NoNewline -ForegroundColor $C.Text }
    }
    Write-Host ('  ' + $res.Note) -ForegroundColor $C.Dim

    Add-Result $chk.Name $res.Status $res.Note $res.InstallMethod $res.InstallArg
}

# ===========================================================================
#  VS CODE EXTENSIONS PASS
# ===========================================================================

$requiredExtensions = @(
    'ms-python.python',
    'ms-python.vscode-pylance',
    'ms-python.debugpy',
    'ms-toolsai.jupyter',
    'ms-azuretools.vscode-azureresourcegroups',
    'ms-azuretools.vscode-docker',
    'ms-vscode.azure-account',
    'ms-vscode.azurecli',
    'GitHub.copilot',
    'GitHub.copilot-chat',
    'ms-azuretools.vscode-bicep',
    'humao.rest-client'
)

Write-Host ("  [{0,2}/{0}] " -f ($total + 1)) -NoNewline -ForegroundColor $C.Dim
Write-Host '⟳ ' -NoNewline -ForegroundColor $C.Warn
Write-Host (Fmt 'Checking VS Code extensions ...' 40) -NoNewline -ForegroundColor $C.Text

$installedExtensions = @()
$builtinDiskSet      = @()
$bundlesCopilot      = $false
$codePresent = Test-Cmd 'code'
if ($codePresent) {
    # User-installed extensions PLUS any bundled ones discoverable on disk.
    $userExtensions = @(& code --list-extensions 2>$null)
    $builtinDiskSet = @(Get-VSCodeBuiltinExtensions)
    $installedExtensions = @($userExtensions + $builtinDiskSet | Sort-Object -Unique)

    # Determine VS Code version — Copilot & Copilot Chat are bundled built-in
    # from 1.116 onward, so on a recent VS Code they are present by definition.
    $vsRaw = (& code --version 2>$null | Select-Object -First 1)
    if ($vsRaw) {
        try { $bundlesCopilot = ([version]($vsRaw.Trim()) -ge [version]'1.116.0') } catch { }
    }
}
$missingExtensions = @()
foreach ($ext in $requiredExtensions) {
    if (-not (Test-ExtPresent $ext)) { $missingExtensions += $ext }
}

if (-not $codePresent) {
    Write-Host '⚠ REVIEW ' -NoNewline -ForegroundColor $C.Warn
    Write-Host '  VS Code not present yet' -ForegroundColor $C.Dim
} elseif ($missingExtensions.Count -eq 0) {
    Write-Host '✓ OK     ' -NoNewline -ForegroundColor $C.OK
    Write-Host ("  {0}/{0} present" -f $requiredExtensions.Count) -ForegroundColor $C.Dim
} else {
    Write-Host '✗ MISSING' -NoNewline -ForegroundColor $C.Bad
    Write-Host ("  {0}/{1} present" -f ($requiredExtensions.Count - $missingExtensions.Count), $requiredExtensions.Count) -ForegroundColor $C.Dim
}

# ===========================================================================
#  RENDER THE REPORT
# ===========================================================================

Write-Pipeline
Write-Host ''
Write-Host '  COMPONENT READINESS REPORT' -ForegroundColor $C.Head
Write-Host ''
Write-TableHeader
$i = 1
foreach ($r in $results) {
    Write-TableRow -Index $i -Name $r.Name -Status $r.Status -Note $r.Note
    $i++
}
Write-TableFooter

# Extensions sub-report
Write-Host ''
Write-Host '  VS CODE EXTENSIONS' -ForegroundColor $C.Head
if (-not $codePresent) {
    Write-Host '   ⚠ VS Code not detected — extensions will be installed after VS Code.' -ForegroundColor $C.Warn
} else {
    foreach ($ext in $requiredExtensions) {
        $present   = Test-ExtPresent $ext
        $isBuiltin = Test-ExtBuiltin $ext
        $mark = if ($present) { '✓' } else { '✗' }
        $col  = if ($present) { $C.OK } else { $C.Bad }
        Write-Host '   ' -NoNewline
        Write-Host $mark -NoNewline -ForegroundColor $col
        Write-Host ('  ' + $ext) -NoNewline -ForegroundColor $C.Dim
        if ($present -and $isBuiltin) {
            Write-Host '   (built-in)' -ForegroundColor $C.Accent
        } else {
            Write-Host ''
        }
    }
    $extReady = $requiredExtensions.Count - $missingExtensions.Count
    Write-Host ("   → {0}/{1} extensions present." -f $extReady, $requiredExtensions.Count) -ForegroundColor $C.Text
}

# Readiness gauge (components + extensions group as one)
$componentReady = ($results | Where-Object { $_.Status -eq 'OK' }).Count
$componentTotal = $results.Count
$extGroupReady  = if (-not $codePresent) { 0 } elseif ($missingExtensions.Count -eq 0) { 1 } else { 0 }
Write-Gauge -Ready ($componentReady + $extGroupReady) -Total ($componentTotal + 1)
Write-Legend

# ===========================================================================
#  PROVISIONING (after confirmation)
# ===========================================================================

$toInstall   = $results | Where-Object { $_.Status -in @('MISSING','WARN') -and $_.InstallMethod -ne 'none' }
$needsExtFix = ($codePresent -and $missingExtensions.Count -gt 0) -or (-not $codePresent)

Write-Host ''
if (-not $toInstall -and -not $needsExtFix) {
    Write-Host '  ╔══════════════════════════════════════════════════════════════╗' -ForegroundColor $C.OK
    Write-Host '  ║   ✓  ENVIRONMENT FULLY READY — no provisioning required.     ║' -ForegroundColor $C.OK
    Write-Host '  ╚══════════════════════════════════════════════════════════════╝' -ForegroundColor $C.OK
}
else {
    Write-Host '  The following actions are pending:' -ForegroundColor $C.Head
    foreach ($t in $toInstall) {
        Write-Host ('    • ' + $t.Name + '  (' + $t.InstallMethod + ': ' + $t.InstallArg + ')') -ForegroundColor $C.Warn
    }
    if ($needsExtFix) {
        if (-not $codePresent) {
            Write-Host '    • VS Code extensions  (after VS Code is installed)' -ForegroundColor $C.Warn
        } else {
            foreach ($e in $missingExtensions) {
                Write-Host ('    • VS Code extension: ' + $e) -ForegroundColor $C.Warn
            }
        }
    }
    Write-Host ''

    if ($ReportOnly) {
        Write-Host '  -ReportOnly specified: skipping installation.' -ForegroundColor $C.Dim
    }
    else {
        $answer = Read-Host '  Provision all missing components now? (Y/N)'
        if ($answer -match '^(y|yes)$') {
            Write-Host ''
            Write-Host '  ── Provisioning ────────────────────────────────────────────' -ForegroundColor $C.Brand2

            foreach ($t in $toInstall) {
                Write-Host ('  ▶ Installing ' + $t.Name + ' ...') -ForegroundColor $C.Accent
                switch ($t.InstallMethod) {
                    'winget' {
                        & winget install --id $t.InstallArg -e --silent `
                            --accept-package-agreements --accept-source-agreements
                    }
                    'pip' {
                        & python -m pip install --upgrade $($t.InstallArg -split ' ')
                    }
                    'pip-ensure' {
                        & python -m ensurepip --upgrade
                        & python -m pip install --upgrade pip
                    }
                    'uv' {
                        # uv is dramatically faster than pip for resolving/installing.
                        # A uv just installed via pip may not be on PATH in THIS shell,
                        # so resolve its location before falling back to pip.
                        $uvCmd = $null
                        if (Test-Cmd 'uv') {
                            $uvCmd = 'uv'
                        } else {
                            $scriptsDir = (& python -c "import sysconfig; print(sysconfig.get_path('scripts'))" 2>$null)
                            if ($scriptsDir) {
                                $candidate = Join-Path $scriptsDir 'uv.exe'
                                if (Test-Path $candidate) { $uvCmd = $candidate }
                            }
                        }
                        $pkgs = $t.InstallArg -split ' '
                        if ($uvCmd) {
                            # Install GLOBALLY into the single system Python 3.12 interpreter
                            # only — not across every Python version on the machine.
                            #   -q                 : quiet — suppress uv's verbose resolution log
                            #   --prerelease=allow : Agent Framework connectors pin Azure SDK
                            #                        pre-release builds, which uv skips by default
                            Write-Host ('    using uv (' + $uvCmd + ') — installing globally into system Python 3.12') -ForegroundColor $C.Dim
                            & $uvCmd pip install --system --python 3.12 -q --prerelease=allow $pkgs
                        } else {
                            Write-Host '    ⚠ uv not found on PATH — falling back to pip for this item.' -ForegroundColor $C.Warn
                            & python -m pip install --upgrade --pre $pkgs
                        }
                    }
                    'manual' {
                        Write-Host ('    ⚠ Manual step required: ' + $t.InstallArg) -ForegroundColor $C.Warn
                    }
                }
                if ($LASTEXITCODE -eq 0 -or $t.InstallMethod -eq 'manual') {
                    Write-Host ('    ✓ Done: ' + $t.Name) -ForegroundColor $C.OK
                } else {
                    Write-Host ('    ✗ Failed (exit ' + $LASTEXITCODE + '): ' + $t.Name) -ForegroundColor $C.Bad
                }
            }

            # Extensions — only after VS Code exists on PATH
            if (Test-Cmd 'code') {
                $extToFix = if ($missingExtensions.Count -gt 0) { $missingExtensions } else { @() }
                $vscodeUpgraded = $false
                foreach ($e in $extToFix) {
                    Write-Host ('  ▶ Installing extension ' + $e + ' ...') -ForegroundColor $C.Accent

                    $r = Install-CodeExtension $e

                    # Self-heal: the usual reason Copilot (and similar) fail while
                    # others succeed is an outdated VS Code. Upgrade once, then retry.
                    if (-not $r.Ok -and -not $vscodeUpgraded -and
                        ($r.Output -match 'not compatible|Unable to install|requires|version')) {
                        Write-Host '    ⚠ Extension needs a newer VS Code — upgrading VS Code, then retrying...' -ForegroundColor $C.Warn
                        & winget upgrade --id Microsoft.VisualStudioCode -e --silent `
                            --accept-package-agreements --accept-source-agreements | Out-Null
                        $vscodeUpgraded = $true
                        $r = Install-CodeExtension $e
                    }

                    if ($r.Ok) {
                        Write-Host ('    ✓ Done: ' + $e) -ForegroundColor $C.OK
                    } else {
                        Write-Host ('    ✗ Failed: ' + $e) -ForegroundColor $C.Bad
                        if ($r.Output) {
                            foreach ($ln in ($r.Output -split "`r?`n")) {
                                if ($ln.Trim()) { Write-Host ('      | ' + $ln.Trim()) -ForegroundColor $C.Dim }
                            }
                        }
                        if ($r.Output -match 'not compatible|Unable to install|requires|version') {
                            Write-Host '      → Update VS Code and retry:' -ForegroundColor $C.Warn
                            Write-Host '          winget upgrade --id Microsoft.VisualStudioCode -e' -ForegroundColor $C.Warn
                        } elseif ($r.Output -match 'getaddrinfo|ENOTFOUND|ETIMEDOUT|network|proxy|tunnel|certificate|self.signed') {
                            Write-Host '      → Network/proxy issue reaching the marketplace. Verify access to:' -ForegroundColor $C.Warn
                            Write-Host '          https://marketplace.visualstudio.com' -ForegroundColor $C.Warn
                        } else {
                            Write-Host ('      → Retry manually in a NON-elevated terminal:') -ForegroundColor $C.Warn
                            Write-Host ('          code --install-extension ' + $e + ' --force') -ForegroundColor $C.Warn
                        }
                    }
                }
            } else {
                Write-Host '  ⚠ VS Code CLI not yet on PATH. Re-run this script in a NEW' -ForegroundColor $C.Warn
                Write-Host '    elevated terminal to finish installing extensions.' -ForegroundColor $C.Warn
            }

            Write-Host ''
            Write-Host '  ✓ Provisioning pass complete. Re-run the script to re-validate.' -ForegroundColor $C.OK
        }
        else {
            Write-Host '  Skipped installation by user choice.' -ForegroundColor $C.Dim
        }
    }
}

# ===========================================================================
#  WRITE MARKDOWN REPORT LOG
# ===========================================================================

$stamp   = Get-Date -Format 'yyyyMMdd_HHmmss'
$logPath = Join-Path (Get-Location) ("AIOps_Lab_Readiness_Report_$stamp.md")

$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('# AIOps Lab — Environment Readiness Report')
[void]$sb.AppendLine('')
[void]$sb.AppendLine("**Generated:** $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
[void]$sb.AppendLine("**Machine:** $env:COMPUTERNAME    **User:** $env:USERNAME")
[void]$sb.AppendLine("**OS build:** $build    **PowerShell:** $($PSVersionTable.PSVersion)")
[void]$sb.AppendLine('')
[void]$sb.AppendLine('## Components')
[void]$sb.AppendLine('')
[void]$sb.AppendLine('| # | Component | Status | Version / Note |')
[void]$sb.AppendLine('|---|-----------|--------|----------------|')
$j = 1
foreach ($r in $results) {
    [void]$sb.AppendLine("| $j | $($r.Name) | $($r.Status) | $($r.Note) |")
    $j++
}
[void]$sb.AppendLine('')
[void]$sb.AppendLine('## VS Code Extensions')
[void]$sb.AppendLine('')
if (-not $codePresent) {
    [void]$sb.AppendLine('VS Code not detected; extensions pending VS Code install.')
} else {
    [void]$sb.AppendLine('| Extension | Status |')
    [void]$sb.AppendLine('|-----------|--------|')
    foreach ($ext in $requiredExtensions) {
        $isPresent = Test-ExtPresent $ext
        $isBuilt   = Test-ExtBuiltin $ext
        $st = if ($isPresent -and $isBuilt) { 'INSTALLED (built-in)' }
              elseif ($isPresent) { 'INSTALLED' }
              else { 'MISSING' }
        [void]$sb.AppendLine("| $ext | $st |")
    }
}
[void]$sb.AppendLine('')
$readyCount = ($results | Where-Object { $_.Status -eq 'OK' }).Count
[void]$sb.AppendLine("**Summary:** $readyCount/$($results.Count) components ready; " +
                     "$($requiredExtensions.Count - $missingExtensions.Count)/$($requiredExtensions.Count) extensions present.")

Set-Content -Path $logPath -Value $sb.ToString() -Encoding UTF8

Write-Host ''
Write-Host ('  📄 Report saved to: ' + $logPath) -ForegroundColor $C.Brand
Write-Host ''
Write-Host '  ===============================================================' -ForegroundColor $C.Brand2
Write-Host '   Validation finished.' -ForegroundColor $C.Head
Write-Host '  ===============================================================' -ForegroundColor $C.Brand2
Write-Host ''