# AIOps Lab Environment Validator

> Environment Readiness Validator & Provisioner for the **AIOps Engineering: Building Intelligent Operations at Scale** course (Python + Azure track) on Windows 11.

A single self-contained PowerShell 7 script that scans a participant workstation for every tool the labs require, prints a colourful readiness report, and — after explicit confirmation — provisions any missing components via `winget`, `pip`, and `uv`.

```
      ___    ____ ____
     /   |  /  _// __ \ ____  _____
    / /| |  / / / / / // __ \/ ___/
   / ___ |_/ / / /_/ // /_/ (__  )
  /_/  |_/___/ \____// .___/____/
                    /_/
   AIOps Engineering | Lab Environment Readiness Validator
```

---

## Features

- **Readiness report** — a live, one-line-per-component scan that resolves to ✓ / ⚠ / ✗ as each probe completes.
- **Toolchain flow diagram** and a **readiness gauge** showing the percentage of components ready.
- **VS Code extension auditing** — detects both marketplace-installed *and* bundled built-in extensions (e.g. GitHub Copilot / Copilot Chat, which became built-in around VS Code 1.116).
- **Guarded provisioning** — installs only after you confirm, using the right method per tool (`winget` / `pip` / `uv` / `ensurepip` / manual).
- **Self-healing extension install** — upgrades VS Code automatically and retries if an extension reports it needs a newer editor.
- **Markdown report log** — writes a timestamped `AIOps_Lab_Readiness_Report_*.md` to the working directory on every run.
- **`-ReportOnly` mode** — validate and write the report without installing anything.

## Components checked

| Component | Install method |
|-----------|----------------|
| winget (App Installer) | manual (MS Store) |
| Visual Studio Code | winget — `Microsoft.VisualStudioCode` |
| Git CLI | winget — `Git.Git` |
| Python 3.12 | winget — `Python.Python.3.12` |
| pip | `ensurepip` |
| uv (fast package manager) | pip |
| Azure CLI | winget — `Microsoft.AzureCLI` |
| Docker Desktop | winget — `Docker.DockerDesktop` |
| Windows Terminal | winget — `Microsoft.IntelligentTerminal` |
| Microsoft Agent Framework (core + Azure AI + DevUI) | uv — `agent-framework-core agent-framework-azure-ai agent-framework-devui` (global, system Python 3.12, `--prerelease=allow`) |

> **Why not the `agent-framework` meta-package?** Its `core[all]` extra is currently
> unsolvable — it transitively pins `azure-search-documents==11.7.0b2`, a build that was
> never published. Installing it makes uv emit pages of "No solution found" output. The
> script installs the granular packages instead, and runs uv with `-q` for quiet output.

> REST API testing is provided by the **REST Client** VS Code extension (`humao.rest-client`), not a standalone app.

### VS Code extensions validated

`ms-python.python`, `ms-python.vscode-pylance`, `ms-python.debugpy`, `ms-toolsai.jupyter`,
`ms-azuretools.vscode-azureresourcegroups`, `ms-azuretools.vscode-docker`, `ms-vscode.azure-account`,
`ms-vscode.azurecli`, `GitHub.copilot`, `GitHub.copilot-chat`, `ms-azuretools.vscode-bicep`, `humao.rest-client`

## Requirements

- **Windows 11** (build ≥ 22000 — older builds warn but continue).
- **PowerShell 7+** (`pwsh`). The script declares `#Requires -Version 7.0`.
- **Administrator** privileges — the script installs system-wide software and exits if not elevated.
- Internet access to the Microsoft Store, `winget` sources, PyPI, and the VS Code marketplace.

## Project layout

```
.
├── run.cmd                                   ← run this (single entry point)
└── scripts/
    └── Validate-AIOps-Environment.ps1        ← the validator itself
```

## Usage

### Easiest — `run.cmd` (Command Prompt, Terminal, or double-click)

```bat
run.cmd
run.cmd -ReportOnly
```

`run.cmd` is the only entry point you need. It makes the validator runnable from a plain
Command Prompt or Terminal tab: it selects PowerShell 7 (`pwsh`), bypasses the execution
policy for that process only, and self-elevates to Administrator. Any arguments
(e.g. `-ReportOnly`) are forwarded to the script. The readiness report is written to the
project root.

### Manual — from an elevated PowerShell 7 terminal

Right-click *PowerShell 7 (pwsh)* → *Run as administrator*, then from the project root:

```powershell
# Full validation + provisioning (prompts before installing)
.\scripts\Validate-AIOps-Environment.ps1

# Validate only — write the report, install nothing
.\scripts\Validate-AIOps-Environment.ps1 -ReportOnly
```

### Execution policy

The script checks the effective execution policy at startup and, if it is `Restricted` or
`AllSigned`, relaxes it to `Bypass` for the **current process only** — it never changes your
user or machine policy. If you launch the `.ps1` directly and a restrictive policy blocks it
from even starting, run it (or just use `run.cmd`) with an explicit bypass:

```powershell
pwsh -ExecutionPolicy Bypass -File .\scripts\Validate-AIOps-Environment.ps1
```

## Output

- A colourised console report (table, extension list, toolchain flow, and readiness gauge).
- A Markdown log file: `AIOps_Lab_Readiness_Report_<yyyyMMdd_HHmmss>.md` in the current directory, containing the component table, extension status, and a summary line.

## Status legend

| Symbol | Meaning |
|--------|---------|
| ✓ INSTALLED | Ready |
| ⚠ REVIEW | Present but needs attention (wrong version, not on PATH, partial install) |
| ✗ MISSING | Not found |

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). For common issues, see [TROUBLESHOOTING.md](TROUBLESHOOTING.md).

## License

Released under the [MIT License](LICENSE).
