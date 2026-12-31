# Salman’s Unpaid IT Department — Windows checks

Use Windows 11 on a test PC or VM. Take a snapshot first if you plan to exercise the actions that change Windows. Keep real saves and personal reports out of the test directory.

## Offline suite

Run the **Windows tests** workflow on the test branch (includes a separate online step), or run the following command from a trusted checkout where local scripts are permitted.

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

## Existing tools

The offline suite now includes tests/Features.ps1 and tests/Desktop.ps1. The first checks calculation logic, both languages, snapshot consent and the report field list. The second exercises the WPF invoice, actual button clicks, exporting a temporary PNG, panel switching and the live window without opening a network connection.

| Manual check | Expected behavior |
| --- | --- |
| First launch | Extract to a new folder. Missing files should lead to Startup-Help.html if available. Read the help on a policy block. Never lower device policy for this test. |
| Dashboard and gaming | Compare a normal PC and a laptop on battery. Check memory, data gaps, display and power. No processes or settings change. |
| Ping graph | Run on a network you control, stop early and close. Test connection loss, a missing gateway and a timed finish. Confirm the summary and no continuing pings. |
| Changes | Decline the first snapshot, then opt in. Compare after a test app update. Cancelling a new baseline should leave the previous one intact. |
| Share preview | Verify the report before copying. Check that the text file matches the preview and that no chat is opened. |
| Invoice | Use all five ratings and the coffee button. Save in English and Arabic. Check the complete image including the last line after scrolling. Launch another task and verify a fresh ticket. |

## First v1.2 play test

Start with the [illustrated test guide](First-Test.html). The trial is complete when the results can be explained and reproduced. No driver install is required.

| Exercise | Expected evidence |
| --- | --- |
| Practice with internet disconnected | Both sample charts load, A has 13 frames above 25 ms and B has 4. B has a higher 1% low despite a slightly lower average. Reset clears the display. |
| Wrong choices | No game selected, a blank target, zero target or a non-numeric cap gives a specific prompt. A goal of 144 on a 60 Hz display triggers a warning. A cap of 60 also triggers a warning. |
| Record on x64 | Open a real game with its own window. First cancel the consent dialog. Then confirm for the game only. Play the same section twice for 60 seconds with one setting changed. No settings on the PC are applied by the recorder. |
| Fallback | Decline the Windows prompt or close the game before recording. A failed capture leaves the last successful results intact. Try default recording before opting into extra GPU timing. Keep game protection enabled. |
| Timeline | Check the 1% low and slow frame count. Select a second on each chart and confirm the nearest readings. A dash is unavailable data. Check optional ping both on and off. |
| Import | Reopen A and B from My recordings. Reusing the same A file for B should stop with help. A different application or materially different duration should get no winner. |
| Presets | Save, reopen and preview a preset. Load, undo and restore A. Verify the game's files and registry are unchanged. |
| Driver inventory | Audio must exclude ASMedia USB. Find AMD High Definition Audio Device, MediaTek Bluetooth Adapter and MT7925 on a machine with those devices. Confirm that virtual adapters return under Show all devices. |
| Two sources | Check an exact supported board. Decline first, test offline, then retry online. Verify the device name and series on the official site. Try a missing, identical, lower, higher and incomparable proposed version. None should enter the install queue. |
| Usability | Try English and Arabic at 100%, 125% and 150% scaling. Check the two scrollable panes, startup guide, zoomable pictures, short window and keyboard navigation. |

`tests/Gaming.ps1` and `tests/DeviceSources.ps1` use synthetic fixtures, including the comparison edge cases. `tests/Hosted.ps1` is an additional online integration step restricted to disposable GitHub-hosted Windows runners on the test branch. It attempts a public ASUS lookup, verifies PresentMon, presents software-rendered Direct3D frames, records them and reopens the CSV. This cannot validate a particular PC, game, GPU, UAC policy, real install or anti-cheat behavior. No photos or third-party driver packages are bundled.


## Beta 2 game and layout checks

Each push to release/v1.2 still runs the Windows suite. The tests produce short-lived window renders from the sample data. The Windows runner has no game installation. It runs PresentMon against a software-rendered Direct3D window. The ASUS lookup can report an unavailable site without offering a driver.

The profile suite uses generated 30-second files at 60, 120, 144, 165, 240, 280, 360, 540 and 1,000 FPS, two game executable labels and three regional settings. It also checks the exact 2× boundary, percentile rounding, rate limits, known launchers, incompatible runs, modified CSVs, old recordings and different languages. No test changes a game setting.

### Before a public release

1. Test MW4 with shaders ready, then repeat the same private route with a single change. Compare P99, 1% low, the two-budget count and visibility. Repeat in reverse order.
2. Test Marvel Rivals with a fixed hero and sequence in Practice Range, including one test with external scaling off. Use the same frame generation mode within a pair.
3. Verify process selection, real GPU readings, Alt + Tab, the consent dialog and standard-user UAC. Confirm the GUI still gives a helpful result when a protected game provides no data. Do not disable protection.
4. Verify driver inventory on the real board and an unsupported model. Compare the proposed version from Norton against the correct device. No install is required for this test.
5. Keep updated graphics, route and monitor notes with test results. A chart cannot establish input lag, prove a performance gain or replicate every multiplayer map.


## Beta 3 recording and graphics checks

- Run tests/Recorder.ps1 offline. Its six invalid requests exercise the same worker as the app from both languages. All must stop before download or elevation. Confirm that another process with twice as many frames never wins a selected-process recording.
- On the hosted Windows runner, tests/Hosted.ps1 runs the same recorder and result reader on two 60-second Direct3D workloads. This does not validate game-specific behavior or the approval prompt of a standard Windows account.
- On a normal gaming PC, enter a match before selecting the game. Start with 30 seconds and extra timing off. Decline the prompt once to test recovery. After approval on a later run, return within ten seconds, play the whole route, then confirm that the three timing values appear after the run. Keep all protection on.
- Test both games at each available output resolution. Open Higher FPS settings, switch game and resolution, test two manual readings, then return to the original test. The recording plan and scores must be unchanged. Close the window and check that manual readings clear.
- Compare two equivalent runs using the displayed suggestions, with a single manual change. Verify actual menu labels and visibility on the installed game build. Record missing options as unavailable. Confirm behavior with game restart, few frames and cancelled permission.
