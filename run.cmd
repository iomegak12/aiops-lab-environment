@echo off
setlocal EnableExtensions
REM ===========================================================================
REM  AIOps Lab Environment Validator - launcher
REM  Makes the PowerShell script runnable from a plain Command Prompt or
REM  Terminal tab by:
REM    1. Preferring PowerShell 7 (pwsh), which the script requires.
REM    2. Bypassing the execution policy for THIS process only.
REM    3. Self-elevating to Administrator (the script installs system software).
REM  Any arguments you pass (e.g. -ReportOnly) are forwarded to the script.
REM ===========================================================================

set "ROOT=%~dp0"
set "SCRIPT=%ROOT%scripts\Validate-AIOps-Environment.ps1"

if not exist "%SCRIPT%" (
    echo [X] Cannot find the validator script.
    echo     Expected at: "%SCRIPT%"
    pause
    exit /b 1
)

REM --- Pick the PowerShell engine: PS7 (pwsh) preferred, else Windows PowerShell
where pwsh >nul 2>&1
if %ERRORLEVEL%==0 (
    set "PS=pwsh"
) else (
    echo [!] PowerShell 7 ^(pwsh^) was not found - the script requires PowerShell 7+.
    echo     Install it with:  winget install --id Microsoft.PowerShell -e
    echo     Trying Windows PowerShell anyway ^(the version gate may stop it^)...
    set "PS=powershell"
)

REM --- Already elevated? Run directly. Otherwise relaunch elevated.
REM  The readiness report is written to the current directory, so we run from
REM  the project root (where this launcher lives), not scripts\.
net session >nul 2>&1
if %ERRORLEVEL%==0 (
    "%PS%" -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" %*
) else (
    echo Requesting administrator privileges...
    "%PS%" -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%PS%' -Verb RunAs -WorkingDirectory '%ROOT%' -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','%SCRIPT%' %*"
)

endlocal
