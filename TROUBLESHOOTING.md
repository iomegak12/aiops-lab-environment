# Troubleshooting

Common issues running `Validate-AIOps-Environment.ps1` and how to resolve them.

---

## The script won't run

### "running scripts is disabled on this system"
PowerShell's execution policy is blocking the script. The simplest fix is to use the
bundled launcher, which bypasses the policy for its own process:

```bat
run.cmd
```

Or allow scripts for the current session only and run the `.ps1` directly:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\scripts\Validate-AIOps-Environment.ps1
# equivalently, in one shot:
pwsh -ExecutionPolicy Bypass -File .\scripts\Validate-AIOps-Environment.ps1
```

The script also relaxes the policy to `Bypass` for its own process at startup when it
detects a `Restricted` / `AllSigned` policy — it never changes your user or machine policy.

### "The script 'Validate-AIOps-Environment.ps1' cannot be run because it contains a '#Requires' statement for PowerShell 7.0"
You are running it under **Windows PowerShell 5.1**. Install and use **PowerShell 7+**:

```powershell
winget install --id Microsoft.PowerShell -e
```

Then launch `pwsh`, not `powershell`.

### "ELEVATION REQUIRED" banner appears and the script exits
The script installs system-wide software and must run elevated. Close the window,
right-click **PowerShell 7 (pwsh)** → **Run as administrator**, and re-run it.

---

## Display / rendering

### Box-drawing characters or glyphs (✓ ⚠ ✗ █) look garbled
The script sets the console to UTF-8 automatically, but a non–Unicode font can still
mangle output. Use **Windows Terminal** with a font such as *Cascadia Code* / *Cascadia Mono*.
Avoid the legacy `conhost` console.

---

## Detection issues (false ✗ / ⚠)

### A tool I installed shows as ✗ MISSING
Most checks use `Get-Command`, which only finds executables on the **PATH**. After
installing via `winget`, the PATH in your *current* shell is stale. **Open a new
elevated terminal** and re-run the script.

### Docker shows "⚠ Installed; CLI not on PATH (restart?)"
Docker Desktop is installed but `docker` isn't resolvable yet. Start Docker Desktop
at least once, then sign out / restart, and re-run the script.

### Python shows "⚠ Found vX (course expects 3.12.x)"
A different Python version is first on PATH. Install 3.12 and ensure it (or the
`py -3.12` launcher) is available:

```powershell
winget install --id Python.Python.3.12 -e
```

### Agent Framework shows "⚠ Partial (n/3) — reinstall all"
Fewer than three of `agent-framework-core` / `agent-framework-azure-ai` /
`agent-framework-devui` are present. Reinstall all three:

```powershell
uv pip install --system -q --prerelease=allow `
  agent-framework-core agent-framework-azure-ai agent-framework-devui
```

### `uv` prints pages of "No solution found" when installing Agent Framework
This happens if you install the **`agent-framework` meta-package** (or `core[all]`)
directly. Its `[all]` extra transitively pins `azure-search-documents==11.7.0b2`, a
build that was never published, so uv rejects every candidate and prints its full
resolution proof. The script avoids this by installing the granular packages above —
note there is **no plain `agent-framework`** in the command. If you must install it
yourself, list only the connectors you need (e.g. `agent-framework-core`,
`agent-framework-azure-ai`, `agent-framework-devui`) and skip `[all]`.

---

## VS Code extensions

### Copilot / Copilot Chat shows as present but I never installed it
These ship **built-in** with VS Code 1.116+. The script infers their presence from
the VS Code version and marks them `(built-in)`. This is expected.

### An extension fails with "not compatible" / "requires a newer version"
Your VS Code is outdated. The script attempts an automatic upgrade-and-retry, but
you can do it manually:

```powershell
winget upgrade --id Microsoft.VisualStudioCode -e
```

### Extension install fails with a network/proxy error
(`getaddrinfo`, `ENOTFOUND`, `ETIMEDOUT`, certificate, or proxy messages.)
Verify access to the marketplace from your network:

- https://marketplace.visualstudio.com

Configure your corporate proxy for `code` if required, then retry.

### Extension install fails for another reason
Retry manually in a **non-elevated** terminal (the `code` CLI can misbehave when elevated):

```powershell
code --install-extension <extension-id> --force
```

---

## winget problems

### `winget` is not recognised
Install **App Installer** from the Microsoft Store, or from <https://aka.ms/getwinget>,
then open a new terminal.

### A `winget install` reports a hash mismatch or source error
Refresh the sources and retry:

```powershell
winget source update
```

---

## Still stuck?

Re-run with `-ReportOnly` to capture a clean report, then attach the generated
`AIOps_Lab_Readiness_Report_*.md` when asking for help. See [CONTRIBUTING.md](CONTRIBUTING.md)
for how to file an issue.
