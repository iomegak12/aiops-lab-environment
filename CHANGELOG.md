# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Project documentation: `README.md`, `CONTRIBUTING.md`, `TROUBLESHOOTING.md`,
  `LICENSE`, `.gitignore`, and this changelog.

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
