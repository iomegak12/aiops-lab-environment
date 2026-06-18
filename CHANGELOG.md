# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Project documentation: `README.md`, `CONTRIBUTING.md`, `TROUBLESHOOTING.md`,
  `LICENSE`, `.gitignore`, and this changelog.
- Windows Terminal component check (winget id `Microsoft.IntelligentTerminal`).
- `Run-Validator.cmd` launcher: runs the script from Command Prompt / Terminal /
  double-click by selecting PowerShell 7, bypassing the execution policy for the
  process, and self-elevating; forwards arguments (e.g. `-ReportOnly`).
- Startup execution-policy guard (`Initialize-ExecutionPolicy`) that relaxes the
  policy to `Bypass` for the current **process only** when it is `Restricted` /
  `AllSigned`, and prints clear guidance if it cannot.

### Changed
- Reorganized the repo: the validator now lives in `scripts/Validate-AIOps-Environment.ps1`
  and the single entry point is `run.cmd` at the project root (renamed from
  `Run-Validator.cmd`). `run.cmd` runs the elevated process from the project root so the
  readiness report still lands there. Docs updated to the new paths.
- Corrected the re-run filename shown in the elevation banner
  (`Validate-AIOpsLabEnvironment.ps1` → `Validate-AIOps-Environment.ps1`) and
  pointed users at `Run-Validator.cmd`.
- REST API testing is now covered by the **REST Client** VS Code extension
  (`humao.rest-client`, already validated) instead of a standalone app.
- Agent Framework + DevUI (and other uv packages) now install **globally into the
  single system Python 3.12 interpreter** only; removed the unpinned
  `uv pip install --system` retry that could target other interpreters.
- **Agent Framework install fixed and quietened.** The script now installs the
  granular packages `agent-framework-core agent-framework-azure-ai
  agent-framework-devui` instead of the `agent-framework` meta-package, whose
  `core[all]` extra is unsolvable (it pins a non-existent
  `azure-search-documents==11.7.0b2`) and made uv emit pages of "No solution
  found" output. uv now runs with `-q` (quiet) and `--prerelease=allow` (the
  Azure connectors depend on Azure SDK pre-releases). The detection probe checks
  the three granular packages (core / azure-ai / devui).

### Removed
- Postman component check and its winget provisioning.

## [1.0.0] - 2026-06-13

### Added
- Initial release of `Validate-AIOps-Environment.ps1`.
- Administrator / OS / PowerShell version guard rails (hard gate on elevation,
  soft warnings for non–Windows 11 builds and PowerShell < 7).
- Live, one-line-per-component validation pass with ✓ / ⚠ / ✗ resolution for:
  winget, Visual Studio Code, Git, Python 3.12, pip, uv, Azure CLI,
  Docker Desktop, Postman, and Microsoft Agent Framework + DevUI.
- VS Code extension auditing across 12 required extensions, including detection
  of bundled built-in extensions (GitHub Copilot / Copilot Chat) shipped with
  VS Code 1.116+.
- Toolchain flow diagram, readiness gauge, and status legend in the console UI.
- Confirmation-gated provisioning via `winget`, `pip`, `uv`, and `ensurepip`,
  with a fallback from `uv` to `pip` when `uv` is not yet on PATH.
- Self-healing extension installer that upgrades VS Code and retries when an
  extension reports it requires a newer editor.
- `-ReportOnly` switch to validate without installing.
- Timestamped Markdown readiness report (`AIOps_Lab_Readiness_Report_*.md`)
  written to the working directory on every run.

[Unreleased]: https://example.com/compare/v1.0.0...HEAD
[1.0.0]: https://example.com/releases/tag/v1.0.0
