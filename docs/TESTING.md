# Salman’s Unpaid IT Department — Windows checks

Use Windows 11 on a test PC or VM. Take a snapshot first if you plan to exercise the actions that change Windows. Keep real saves and personal reports out of the test directory.

## Offline suite

Run the manual **Windows offline checks** workflow, or run the following command from a trusted checkout where local scripts are permitted.

```powershell
powershell.exe -NoProfile -STA -File .\tests\Smoke.ps1
```

This suite uses generated temporary files and fake offers. It also checks the English and Arabic driver screens without calling Windows Update. Run `tests/Drivers.ps1` on its own for the offline driver checks. It does not install packages or run Windows repair. The optional guide logic test runs with `node tests/Guide.cjs` from the repository root. Its clipboard and page controls are simulated.

## Manual tests

| Task | How to test | What to check |
| --- | --- | --- |
| Desktop | Open START-HERE.cmd as a normal user. Check the English start screen. Choose العربية, then English. Tab through all tools and try the optional command toggle. | Both languages fit. The same task stays selected. Commands start collapsed. The Arabic layout mirrors and command text stays left to right. Selecting a tool runs nothing until you press the action button. |
| My PC specs | Compare against Settings and Device Manager. | A system with two GPUs lists both. Missing rates show a suggestion. |
| High ping or lag | Run connected and again offline. | Compare sent and received counts. No reply should be labelled as a missing response. |
| Crashes & restarts | Compare selected dates and providers in Event Viewer. | A missing provider or inaccessible log is identified separately from no matching events. |
| PC report | Choose a temporary local folder twice. | Both reports remain. Search for account names, serial numbers and network addresses before sharing. |
| Cleanup | Cancel the question first. Then open Disk Cleanup and cancel there. | The first cancellation opens nothing. The second reports free space without claiming files were deleted. |
| Storage | Choose a test folder containing a Steam library and a junction. | Check descending sizes. The junction is skipped. |
| Startup | Compare the list with Windows Startup Apps. | No change until you make one in Windows Settings. |
| Repair | Decline the first dialog, then decline UAC. Only run the full test on a disposable Windows installation. | SFC is skipped after DISM reports an error. The final Windows message remains visible until dismissed. |
| Install gaming apps | Cancel and check that nothing installs. Choose a single package on a test VM. | Confirm the displayed package, observe WinGet and check the installed app. The NVIDIA choice opens the official site. |
| Driver manager | Scan a test PC online and offline. Search for audio and صوت. Compare against Device Manager. | Offline results retain the local inventory when available. A scan failure never reports zero updates as success. Only code 28 counts as a missing driver. |
| Update All | Cancel UAC, then cancel review. Uncheck every box. | No download or installation. The final button disables when nothing is selected. Firmware and manual offers stay out. |
| Backup gate | Use disposable test data for an incomplete export, changed revision, failed download or pending restart. | No installation. Partial output remains separate and the error identifies the stage. |
| Live driver installation | Only with permission in a disposable Windows 11 environment, approve one known matching test driver. | Check %ProgramData% for the folder and manifest, confirm the package in Device Manager, then verify the individual results and restart advice. Test a manual recovery from the exported folder. No automatic restart. |
| Driver backup | Try a destination with spaces on a separate drive. Decline UAC once, then approve on a test PC. | A successful folder contains INF files. Incomplete exports stay marked. |
| Back up game saves | Copy test files, include an Arabic filename, then test an empty source, a link and a destination inside the source. | Verify the first copy and manifest. Invalid operations stop. No existing file is replaced. |

Test the app at your usual display scale and with a standard user. Record the Windows build, PowerShell version, tool, exact steps and redacted output when reporting a bug. Avoid uploading backup files or full logs.
