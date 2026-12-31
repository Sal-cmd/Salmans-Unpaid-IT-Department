@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "errorlevel="
rem Only ever use the Windows copy of Windows PowerShell.
set "bin=%SystemRoot%\System32"
if exist "%SystemRoot%\Sysnative\cmd.exe" set "bin=%SystemRoot%\Sysnative"
set "ps=%bin%\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%ps%" goto powershell
for %%F in (HelpDesk.ps1 Tools.ps1 Files.ps1 Checks.ps1 Snapshots.ps1 Live.ps1 Live.xaml Invoice.ps1 Invoice.xaml DriverManager.ps1 DriverEngine.ps1 DeviceSources.ps1 SourcePanel.ps1 Gaming.ps1 GamingWindow.ps1 GameCapture.ps1 GameRecorder.ps1 Gaming.xaml GameMetrics.cs GameProfiles.ps1 FpsGuide.json GameReport.ps1 GameReport.xaml DriverWindow.xaml Window.xaml catalog.json) do (
    if not exist "%~dp0src\%%F" goto missing
)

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
echo The app stopped. Keep the error above for reference.
echo If Windows requires a signature, check your device policy first.
echo Only review the ZIP instructions if you trust the files and your PC allows it.
goto help

:powershell
set "result=2"
echo This app needs the built-in Windows PowerShell 5.1 on Windows 11.
goto help

:missing
set "result=3"
echo Some files are missing. Right-click the ZIP and choose Extract All.
echo Open the new folder and double-click START-HERE.cmd there.
:help
if not "%~1"=="" exit /b %result%
if exist "%~dp0docs\Startup-Help.html" (
    echo Opening the illustrated startup guide in your browser.
    start "" "%~dp0docs\Startup-Help.html"
) else (
    echo Keep the docs and src folders together with START-HERE.cmd.
    echo After extraction, see docs\Startup-Help.html for the picture guide.
)
pause
exit /b %result%
