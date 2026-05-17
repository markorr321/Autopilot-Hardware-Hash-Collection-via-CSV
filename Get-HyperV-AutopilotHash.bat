@echo off
setlocal enabledelayedexpansion

REM ============================================================================
REM Check for administrator privileges and auto-elevate if needed
REM ============================================================================

net session >nul 2>&1
if %errorLevel% == 0 (
    goto :RunScript
)

echo Requesting administrator privileges...
echo.
powershell -Command "Start-Process '%~f0' -Verb RunAs -ArgumentList '%*'"
exit /b

:RunScript
cls
echo.
echo ============================================================================
echo  AutoPilot Hardware Hash Collection - Hyper-V VM
echo  Administrator Mode
echo ============================================================================
echo.

REM Locate the PowerShell script in the same folder as this bat file
set "PS_SCRIPT=%~dp0Get-HyperV-AutopilotHash.ps1"

if not exist "%PS_SCRIPT%" (
    echo ERROR: Get-HyperV-AutopilotHash.ps1 was not found.
    echo        Please ensure both files are in the same folder:
    echo          %~dp0
    echo.
    pause
    exit /b 1
)

REM Build optional arguments
set "PS_ARGS="

REM First argument = VM name (optional)
if not "%~1"=="" (
    set "PS_ARGS=%PS_ARGS% -VMName "%~1""
)

REM Second argument = output path (optional)
if not "%~2"=="" (
    set "PS_ARGS=%PS_ARGS% -OutputPath "%~2""
)

REM Launch the PowerShell script
PowerShell.exe -NoProfile -ExecutionPolicy Bypass -File "%PS_SCRIPT%" %PS_ARGS%

echo.
echo.
set /p "=Press Enter to exit..."

endlocal
