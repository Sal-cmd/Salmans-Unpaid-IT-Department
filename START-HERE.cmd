@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "errorlevel="
rem Only ever use the Windows copy of Windows PowerShell.
set "bin=%SystemRoot%\System32"
if exist "%SystemRoot%\Sysnative\cmd.exe" set "bin=%SystemRoot%\Sysnative"
set "ps=%bin%\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%ps%" goto missing
if not exist "%~dp0src\HelpDesk.ps1" goto missing

rem Keep explicitly configured policies. For an otherwise unconfigured client,
rem use RemoteSigned only in the launched process. Internet markings still apply.
set "policy="
"%ps%" -NoLogo -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; if (@(Get-ExecutionPolicy -List | Where-Object { $_.ExecutionPolicy -ne 'Undefined' }).Count -eq 0) { exit 30 }"
if "%errorlevel%"=="30" set "policy=-ExecutionPolicy RemoteSigned"

rem Pass only the first two arguments as data. The script validates the tool ID.
set "SALMAN_TOOL=%~1"
set "SALMAN_LANG=%~2"
"%ps%" -NoLogo -NoProfile -STA %policy% -File "%~dp0src\HelpDesk.ps1"
set "result=%errorlevel%"
if "%result%"=="0" exit /b 0
echo(
echo Salman's Unpaid IT Department stopped. Read the message above. For a policy or trust warning,
echo review README.md before starting again. No policy change is permanent.
if "%~1"=="" pause
exit /b %result%

:missing
echo Right-click the ZIP, choose Extract All, then open START-HERE.cmd. This app needs Windows PowerShell 5.1.
pause
exit /b 1
