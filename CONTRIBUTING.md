# Contributing

Thanks for your interest in improving the **AIOps Lab Environment Validator**.
This project is a single PowerShell 7 script plus its documentation, so contributions
stay small and focused.

## Ways to contribute

- Report a bug or a false detection (a tool wrongly shown as ✗ / ⚠).
- Add or update a component check or VS Code extension.
- Improve the console UI, the Markdown report, or the docs.

## Getting started

1. Fork and clone the repository.
2. Make sure you have **PowerShell 7+** (`pwsh`) on **Windows 11**.
3. Edit `scripts/Validate-AIOps-Environment.ps1` (the launcher is `run.cmd` at the root).

## Development guidelines

- **Target PowerShell 7.** The script declares `#Requires -Version 7.0`; use modern
  syntax and cmdlets.
- **Keep it self-contained.** No external modules — only built-in cmdlets plus the
  CLIs the course already requires (`winget`, `python`, `pip`, `uv`, `code`, `az`,
  `git`, `docker`).
- **Follow the existing structure.** New tool checks are scriptblocks added to the
  `$checks` array, each returning a hashtable:

  ```powershell
  @{ Status='OK'|'WARN'|'MISSING'; Note='...'; InstallMethod='winget|pip|uv|pip-ensure|manual|none'; InstallArg='...' }
  ```

- **Probe by capability, not assumption.** Prefer `Test-Cmd` / version queries over
  hard-coded paths. Remember that PATH is stale in the current shell right after an install.
- **Preserve the colour palette** (`$C`) and the ✓ / ⚠ / ✗ status vocabulary.
- **Keep provisioning gated.** Never install without the existing confirmation prompt,
  and honour `-ReportOnly`.
- **Use UTF-8 box-drawing glyphs** consistently with the current UI.

## Testing your change

Run both modes from an **elevated** PowerShell 7 terminal:

```powershell
# Safe: validates and writes the report, installs nothing
.\scripts\Validate-AIOps-Environment.ps1 -ReportOnly

# Full run (will prompt before installing)
.\scripts\Validate-AIOps-Environment.ps1

# Or via the launcher (handles PS7 + execution policy + elevation):
.\run.cmd -ReportOnly
```

Verify that:

- The script runs without errors on a clean and a fully-provisioned machine.
- New checks resolve correctly to ✓ / ⚠ / ✗.
- The generated `AIOps_Lab_Readiness_Report_*.md` reflects your change.

## Submitting changes

1. Create a feature branch: `git checkout -b feat/short-description`.
2. Make focused commits with clear messages.
3. Update [CHANGELOG.md](CHANGELOG.md) under **[Unreleased]**.
4. Update [README.md](README.md) / [TROUBLESHOOTING.md](TROUBLESHOOTING.md) if behaviour changed.
5. Open a pull request describing **what** changed and **why**.

## Reporting issues

When filing an issue, include:

- Windows build and `pwsh` version (`$PSVersionTable`).
- The exact command you ran.
- The generated readiness report, if relevant.
- Console output (redact anything sensitive).

By contributing, you agree that your contributions are licensed under the
[MIT License](LICENSE).
