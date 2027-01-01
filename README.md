# Salman’s Unpaid IT Department · v1.2

*Ticket closed. Coffee pending.*

[العربية](README.ar.md) · [Step-by-step guide](docs/Salmans-IT-Guide-v1.2.html) · [Testing](#testing) · [License](LICENSE)

One menu for 18 common gaming PC tasks on Windows 11. The app opens in English. Select **العربية** at the top for Arabic. You can switch back with **English**.

**v1.2.0-beta.3 · Gaming & Drivers Edition · Test build**

## Picture walkthrough

**[Download v1.2 preview for Windows 11](https://github.com/Sal-cmd/Salmans-Unpaid-IT-Department/archive/refs/heads/release/v1.2.zip)** · [GitHub profile](https://github.com/Sal-cmd) · [Release notes](docs/RELEASE.md)

Select a picture to enlarge it. The Windows and app illustrations use sample data. For offline viewing, open `docs/walkthrough` in the extracted folder.

| Download from GitHub | Unblock the ZIP if needed | Extract and open |
| :--: | :--: | :--: |
| [![Open Sal-cmd on GitHub, choose the project, switch to release/v1.2 and select Code then Download ZIP.](docs/walkthrough/01-GitHub.png)](docs/walkthrough/01-GitHub.png) | [![Only for a reviewed, trusted ZIP where allowed. Right-click it, select Properties, General, Unblock if shown, Apply and OK.](docs/walkthrough/Windows-ZIP-Help.png)](docs/walkthrough/Windows-ZIP-Help.png) | [![Choose Extract All and then Extract. Open the new folder and double-click START-HERE.cmd.](docs/walkthrough/02-Windows.png)](docs/walkthrough/02-Windows.png) |

| Your first PC check | Explore all 18 tools |
| :--: | :--: |
| [![Choose My PC specs, then Show my specs. Click العربية for Arabic.](docs/walkthrough/03-First-Check.png)](docs/walkthrough/03-First-Check.png) | [![Use Picture guide in the top bar. Select a tool for instructions or open the guide in docs.](docs/walkthrough/04-Tools.png)](docs/walkthrough/04-Tools.png) |

| PC health and gaming | Live ping monitor | What changed? |
| :--: | :--: | :--: |
| [![Select PC health and Check health. Choose Gaming readiness and Check before playing. Read the advice under each colored card.](docs/walkthrough/05-Readiness.png)](docs/walkthrough/05-Readiness.png) | [![Open monitor, select a duration and press Start. Compare router and internet graphs. Stop and Close to read the summary.](docs/walkthrough/06-Live-Ping.png)](docs/walkthrough/06-Live-Ping.png) | [![Choose Save or compare. Say Yes to save the first snapshot, then run it again later to review the differences.](docs/walkthrough/07-Changes.png)](docs/walkthrough/07-Changes.png) |

| Send this to Salman | Invoice and coffee |
| :--: | :--: |
| [![Preview report, check the text, then copy or save it. Paste into your chat and choose the recipient yourself.](docs/walkthrough/08-Share.png)](docs/walkthrough/08-Share.png) | [![After a check select Invoice, pick a star and click I owe you a coffee. Save invoice writes a PNG into a folder you choose.](docs/walkthrough/09-Invoice.png)](docs/walkthrough/09-Invoice.png) |

| Try Game test | Record A and B | Read the results |
| :--: | :--: | :--: |
| [![Choose Game test, Open game test and Try example. Open the game and press Refresh for a real run.](docs/walkthrough/10-Game-Test.png)](docs/walkthrough/10-Game-Test.png) | [![Select the display and target FPS. Record A, change one setting in your game and record B on the same route.](docs/walkthrough/11-Record.png)](docs/walkthrough/11-Record.png) | [![Click a bar to see that second. Compare the slowest frames, then save a preset for your game.](docs/walkthrough/12-Compare.png)](docs/walkthrough/12-Compare.png) |

| Check your drivers | Compare another version |
| :--: | :--: |
| [![Choose Driver manager and Scan drivers. Filter My devices by category. Open Manufacturer to check a second source.](docs/walkthrough/13-Drivers.png)](docs/walkthrough/13-Drivers.png) | [![Use View details in Norton. Choose the same device, enter the version offered and click Compare. This example uses sample numbers.](docs/walkthrough/14-Manufacturer.png)](docs/walkthrough/14-Manufacturer.png) |

## First run

**Preview download** — Use the ZIP above while v1.2 is in testing. The GitHub branch ZIP may have a different filename and an extra outer folder. Open the folder containing `START-HERE.cmd`.

1. **If PowerShell says `HelpDesk.ps1` is not digitally signed**, review the files and their source first. Only if you trust the download and your device permits it, right-click the original ZIP in Downloads and open **Properties → General**. If **Unblock** appears, tick it, then choose **Apply → OK**. [See the picture](docs/walkthrough/Windows-ZIP-Help.png).
2. Right-click the downloaded ZIP (its name may vary) and select **Extract All**. If you extracted it before, choose a **new folder**. Click **Extract**. Open the new folder and keep the files together.
3. Check the source and review the included scripts. Double-click **START-HERE.cmd** from your usual account. Windows may hide the extension and show **START-HERE**. Leave the black window open while using the app.
4. Select **My PC specs** and click **Show my specs**. This displays information without changing your PC.
5. Pick a different task from the side menu whenever you like. Selecting a task only shows its instructions. Read them before clicking the mint-colored action button.

Open **[Salmans-IT-Guide-v1.2.html](docs/Salmans-IT-Guide-v1.2.html)** in your browser for the exact buttons to press. The guide works offline and cannot run anything on your computer.

> This preview still needs hands-on testing on a Windows 11 PC. Keep an independent copy of important files. Check every backup before formatting a drive.

## Higher FPS settings and the recording fix

Open **Game test → Open game test → Higher FPS settings**. Choose **MW4** or **Marvel Rivals**, then the resolution shown in the game. The selected Windows screen suggests a starting point. The app cannot read or apply your game options. The [interactive guide](docs/First-Test.html#fps) also works offline after extraction.

| Game output | MW4 | Marvel Rivals |
| --- | --- | --- |
| 1080p · 1920 × 1080 | Start at native resolution. Turn off ray tracing if active, then test lower shadow filtering separately. | Keep native resolution. Try Global Illumination off and check character outlines. |
| 2K · 2560 × 1440 | Try Quality upscaling. Check distant targets in motion. | Try Quality upscaling. Check effects during the same ability sequence. |
| 4K · 3840 × 2160 | Try Balanced upscaling. Use Quality if distant detail suffers. | Try Balanced. Test Performance separately if you still need frames and can see ability cues clearly. |

| MW4 · 4K | Marvel Rivals · 2K |
| :--: | :--: |
| [![Open Higher FPS settings. Choose MW4 and 4K. Check your original settings before trying one change.](docs/screens/FpsCod-en.png)](docs/screens/FpsCod-en.png) | [![Choose Marvel Rivals and 2K. Enter A and B by hand only if you have comparable readings.](docs/screens/FpsRivals-en.png)](docs/screens/FpsRivals-en.png) |

Use a supported DLSS, FSR or XeSS mode where available. Skip missing options. Check the gameplay FPS limit first. Keep frame generation off in both runs when measuring base performance. Change one option at a time and undo it if it hurts clarity or smoothness. These suggestions are starting points, with no guaranteed FPS gain.

**Selected a game but saw no frames in Beta 2?** Beta 3 fixes a recording startup error. Open **Game test** from a fresh copy of Beta 3 and start a match. Press **Alt + Tab** to return to the **Game test** window, then click **Refresh**. Select the game itself, skipping the launcher. Leave **Extra GPU timing** off and pick **30 sec → Record A**. Review the PresentMon prompt. If approved, switch back to the game within 10 seconds. Play until the timer ends. Press **Alt + Tab** to return to **Game test** for your average FPS and 1% low. There is no live overlay.

If capture still fails, read the message at the bottom. Leave security and anti-cheat enabled. Try **Import CSV** with a local PresentMon recording. Alternatively, go to **Higher FPS settings** and type comparable before and after FPS readings. Manual entries stay in the window, separate from recordings.

[MW4 PC features and benchmark](https://www.callofduty.com/blog/2026/09/call-of-duty-modern-warfare-4-pc-trailer-tech-specs-features) · [Marvel Rivals graphics options](https://www.marvelrivals.com/gameupdate/20250108/41548_1205270.html)

## Two routes for your first comparison

In **Game test**, choose the game, press **Refresh** and check the selected window. If the only result is a launcher, enter the game and refresh again. **Other** keeps manual selection available. For a repeatable test, start at the same spot and play for 60 seconds in each run.

| Game | A · warm up first | B · change just one setting |
| --- | --- | --- |
| **Call of Duty · MW4** | Wait for shader preparation if shown. Use a private match or training area. Keep the map, bot count and loadout fixed. Sprint to cover, aim, fire and return. | Try one lower shadow setting if available. Keep render resolution, upscaling and the frame cap fixed. |
| **Marvel Rivals** | In Practice Range, keep the hero and targets fixed. Strafe, fire and repeat the same ability sequence. | Try one lower effects setting if available. Watch whether ability cues are still easy to see. |

Check **Frame generation or Lossless Scaling is on** if applicable. Keep it the same in A and B. For a baseline, switch it off in the game or scaling app for both runs. Frame generation can make an overlay show a different FPS count. No game options are changed for you.

**At 240 FPS** each frame has about 4.17 ms. The new count flags frames over twice that budget, about 8.33 ms. The red chart bars still flag frames above 25 ms. **P99** shows the time that 99% of frames met or beat. Lower is better. Click A or B to read that run. Repeat a close result. The sample demonstrates the idea without measuring a game.

Recordings can include your route, notes, game process and display settings. Keep that information private. If you move a recording, move its matching **.mint.json** with it. The CSV contains timing values only alongside PresentMon's process and graphics fields.

**From the Windows app** · Open any picture for a full-size view. The examples use sample data.

| MW4 | Marvel Rivals | Save the result |
| --- | --- | --- |
| [![Choose a game window, set your FPS target and press Record A.](docs/screens/Cod-en.png)](docs/screens/Cod-en.png) | [![Try example shows two 60-second runs. Choose a bar to see details.](docs/screens/Rivals-en.png)](docs/screens/Rivals-en.png) | [![Save result PNG appears after B. The sample picture is marked Example only.](docs/screens/Result-en.png)](docs/screens/Result-en.png) |

After B, use **Slowest frame in A** and **Slowest frame in B** to inspect the worst seconds. **Save result PNG** saves one picture on your PC. It leaves out names of processes, notes, route details, computer identifiers and file paths. If you tried the demo, **Save example PNG** labels it as an example. Nothing is sent.

A short or mismatched B leaves A in place. Record B again with the original duration, profile, display, route, frame generation and sensor settings. Keep your CSV files beside their matching **.mint.json** files. Two ordinary CSVs can show differences, but **Game test** cannot confirm their settings.

## Your first game test

**[Open the picture guide](docs/First-Test.html)** from the extracted ZIP, or click **Pictures** in Game test. On GitHub, use the pictures above.

1. **Game test → Open game test → Try example.** Look for **EXAMPLE ONLY**. Click a red bar. Both graphs use sample numbers. Nothing is downloaded.
2. Start a game. Get past the menus and warm it up. Press **Alt + Tab**, click **Refresh** and select the game window. If you only see the launcher, go back into the game and refresh again.
3. Select the monitor you play on. Enter your target FPS and the frame limit from the game. Type **0** for an unknown limit. Leave the test at **60 sec**. Write a short note such as *Shadows High*. Router and internet ping is optional. Leave **Extra GPU timing** off for your first test. A Windows sound signals the end unless you untick it.
4. Click **Record A**. Read the prompt. The first real recording downloads [PresentMon 2.6.1 x64](https://github.com/GameTechDev/PresentMon/releases/tag/v2.6.1) and checks its SHA-256 before launch. Windows may ask to run PresentMon as administrator. Decline unexpected requests. Switch to the game within **10 seconds**, play a repeatable route for the full minute and return here.
5. Lower just **Shadows** by one step inside the game. Change the note and click **Record B**. Repeat the same route. A higher **1% low** with fewer slow frames is promising. Repeat to check. If the change does not help, put Shadows back in the game.
6. Click **Save preset** for the setup you want. **Restore A fields**, **Load preset** and **Undo load** fill the test form. You control the settings inside the game. **Start over** clears the comparison on screen and keeps your recordings.

**No frames?** Choose the actual game, leave **Extra GPU timing** off, and stay in the game throughout. Keep game protection on. You can use **Import CSV A** and **Import CSV B** offline with two different local PresentMon files. If the game blocks capture, stop there.

**Reading the chart** — Click a bar in A or B. On the graph below, switch between CPU / GPU, Ping, VRAM and Disk activity. The dotted marker points to the same second. Extra GPU timing is optional and can be unavailable. Each bar shows the slowest frame in one second. Red marks frame times above 25 ms. The count includes every frame over that threshold, so a low FPS cap can also produce red bars. Average FPS uses the total time of valid intervals. The 1% low equals 1000 divided by the mean duration in milliseconds of the slowest 1% of frames, rounded up to a whole frame count. **Game test** uses the busiest process and swap chain in the chosen recording. Results describe application frame timing and can differ from displayed FPS or a game overlay. Match the route, display, duration, graphics mode and capture method.

**What stays here** — The app keeps frame data and available readings in `%LOCALAPPDATA%\SalmanIT\Runs`, local notes in `Profiles` and the verified recording helper in `Tools` under the same SalmanIT folder. **My recordings** opens Runs. A CSV contains process names and timing data. Screens and audio are never recorded. CPU and disk activity cover the whole PC. GPU 3D engine use and dedicated memory are for the selected process when available. Readings are sampled roughly once a second and may be missing. Optional ping checks your gateway and Cloudflare (1.1.1.1). A nearby spike is a clue. Only the game can show its own server latency.

## Norton shows drivers but Windows says zero

**My devices** shows installed hardware. **Updates** lists Windows Update offers. **Needs attention** shows device errors. Choose **Audio**, **Bluetooth**, **Wi-Fi** or **Ethernet** to shorten the list. **Show all devices** brings back virtual and supporting components.

- Open **Manufacturer**. Review the exact model. **Check ASUS** is available for ROG STRIX X870-A GAMING WIFI, X870-F GAMING WIFI and G614JV. After confirmation, **Driver manager** requests the public product page. It sends no hardware IDs or serial number. Only selected device families are matched. For another model or an unavailable listing, check your manufacturer's support site.
- In Norton, open **View details** for one device. Use the **proposed driver version**. In **Driver manager**, pick the same device, type it in **Offered version**, then click **Compare**. If the proposed number is missing, leave it alone. Different numbering schemes, including some MediaTek packages, may be impossible to compare. A higher version number alone cannot confirm compatibility.
- **AMD High Definition Audio Device** handles display audio. A Realtek audio package belongs to a different device. **MediaTek Bluetooth Adapter** and **MediaTek Wi-Fi 7 MT7925** have separate drivers. Compare each separately, even if the installed numbers look identical. Neither a manual comparison nor a manufacturer lookup queues an installation.

## Your free invoice

1. Try **My PC specs → Show my specs**, then select **Invoice · 0 QAR** at the top. Before the first task you can open a sample.
2. Pick any of the five stars for a reply from Salman. Try a different star whenever you like.
3. Select **I owe you a coffee** to close the ticket. Choose **Save invoice** and pick a folder for a new PNG. Save before the next task starts a fresh ticket.

Each tool appears once per ticket. A tool name records a visit, not proof of a repair or an installation. Ratings and coffee are local jokes. No money, messages or reviews leave the app. The ticket disappears when you close the app unless you save its picture.

## More tools and startup help

Open **Health & support** in the side menu. Pick a tool and press the mint-colored button. Choosing a tool alone makes no changes.

- **PC health** shows free memory and Windows disk space, two common restart flags and the physical drive status Windows reports. General reminders turn yellow below 4 GiB of free RAM or 20 GiB of disk space, red below 1 GiB or 5 GiB. Grey means a reading is missing. Keep a separate backup even when the indicators are green.
- **Gaming readiness** also checks power, reported refresh rates and three of the largest apps by memory in your session. A 60 Hz or lower reading is a reminder to check the right monitor. Nothing closes and no settings change.
- **Live ping monitor** starts only after you choose **Start**. Pick 5, 10, 15 or 30 minutes. The two graphs share a scale and show the last 60 samples. Figures cover the complete run. Jitter is the mean difference between consecutive replies. A missing reply can reflect filtering. Stop early and close the monitor to see the summary.
- **What changed?** asks before saving your first list of Windows builds, desktop apps, drivers and fixes under `%LOCALAPPDATA%\SalmanIT\Snapshots`. Run **Save or compare** again after a change. An updated version shows both the previous and new entry. Choose **Save new snapshot** only if you want a new baseline. Older lists remain in that folder. They can reveal installed software, so keep them private. Missing Windows entries are possible.
- **Send this to Salman** prepares a short report. Check the preview, copy and paste it into the chat of your choice, fill in what happened and when it started, then check the recipient. **Save report** creates a new local text file. The app never sends it for you.
- **Startup help** opens [illustrated instructions](docs/Startup-Help.html) on a failed double-click launch when the guide is present. For missing files, extract the full ZIP. On a managed device or when a signature is required, follow your administrator’s instructions. The launcher never unblocks files.

### Optional commands

No typing is required. If you already use Terminal, open it in the extracted folder and run `.\START-HERE.cmd check`. For Arabic use `.\START-HERE.cmd ar` or add `ar` after the task, as in `.\START-HERE.cmd ping ar`. Some system and installer messages follow the Windows language.

### Requirements and trust

- Windows 11 desktop with Windows PowerShell 5.1, WPF and Windows Forms. The app uses these built-in components. The optional app installer uses WinGet from Microsoft App Installer.
- This build is unsigned. The launcher respects explicitly configured execution policies. If every policy scope is undefined, it requests `RemoteSigned` for the new PowerShell process only. It makes no permanent policy changes.
- Downloaded files may be blocked by Windows. Review the source and confirm that you trust the download. If your personal PC permits it, use **Properties → Unblock** on the reviewed ZIP, then extract it again. If a managed policy blocks execution, follow your administrator’s instructions. Do not disable Windows security features.
- Windows asks for administrator permission for driver installation, driver export and Windows repair. An app installer may also ask. Decline any unexpected request.

## Choose a task

| In the menu | Optional command | What happens |
| --- | --- | --- |
| My PC specs | `.\START-HERE.cmd check` | Shows CPU, RAM, graphics adapters, driver versions, refresh rates and free space. |
| Game test | `.\START-HERE.cmd gaming` | Compare frame times and system readings, then save your settings as notes. |
| High ping or lag | `.\START-HERE.cmd ping` | Compares 10 router probes with 10 probes to Cloudflare and checks DNS resolution for the Steam store. |
| Crashes & restarts | `.\START-HERE.cmd crashes` | Groups recent failures and restarts from Windows event logs, with suggestions for each event type. |
| Save a PC report | `.\START-HERE.cmd report` | Saves a new text file with hardware, Windows build, uptime, display and disk information. |
| PC health | `.\START-HERE.cmd health` | Check available memory, free space, Windows restart requests and drive health. |
| Gaming readiness | `.\START-HERE.cmd ready` | Check refresh rate, available RAM, disk space, restarts, power and the apps using the most memory. |
| Live ping monitor | `.\START-HERE.cmd live` | Watch separate graphs for your router and Cloudflare while you play. |
| What changed? | `.\START-HERE.cmd changes` | Compare Windows, desktop apps, drivers and installed fixes with a snapshot you save on this PC. |
| Send this to Salman | `.\START-HERE.cmd share` | Make a short preview with Windows, CPU, graphics, memory, refresh rate and free space. Nothing is sent automatically. |
| Free up space | `.\START-HERE.cmd clean` | Opens Disk Cleanup for review. Measures net free space before and after. |
| Find big files | `.\START-HERE.cmd storage` | Ranks files, subfolders and Steam game folders within the folder you choose. |
| Apps at startup | `.\START-HERE.cmd startup` | Highlights common launchers by name and offers to open Windows Startup Apps. |
| Repair Windows | `.\START-HERE.cmd repair` | Requests approval, runs DISM and continues with SFC only after DISM succeeds. |
| Install gaming apps | `.\START-HERE.cmd apps` | Offers Steam, Discord, OBS Studio and 7-Zip through WinGet. NVIDIA App opens its official download page. |
| Driver manager | `.\START-HERE.cmd drivers` | Scans for missing drivers, shows installed versions and checks a backup before installing selected Windows Update drivers. |
| Back up drivers | `.\START-HERE.cmd driverbackup` | Exports third-party driver packages using PnPUtil and checks for INF files. |
| Back up game saves | `.\START-HERE.cmd saves` | Copies a chosen save folder, checks each copy using SHA-256 and writes a manifest. |

## Update drivers

1. Open **Apps & backups → Driver manager → Scan drivers**. Wait for the scan. No drivers install during a scan.
2. Open **My devices** and search for **audio**, **Realtek**, **Bluetooth** or any device name. **Needs attention** lists Windows device errors. Code 28 means Windows reports a missing driver. A device can be working even if its version is unavailable.
3. Open **Updates**. **Update All** appears when eligible drivers are available. It opens a separate review after administrator approval. Check the list, untick anything you want to skip or choose **Cancel**. If everything works, you can leave optional updates alone.
4. Save your work, connect power and keep several GB free on the Windows drive. Click **Back up & install** to approve the checked drivers. Keep the computer on. The screen or network may disconnect briefly.
5. Read each result. Choose **Open backup** or copy the path before closing. Restart if requested and use **Scan again** to check the installed versions. Windows may finish applying changes after a restart.

### What gets updated

The app uses the Windows Update service configured on this PC. It checks connected hardware including sound, display and network devices. Windows decides which packages to offer. No updates found means there were no matching offers during this scan. The PC, motherboard or device maker may have additional versions. Check their official support page if a driver is missing.

**Update All** covers eligible offers from this scan. The tool checks the exact update IDs and revisions again before installation. A changed or unavailable selection stops the batch. Firmware and BIOS offers identified by their metadata, competing offers for the same hardware ID and class, incomplete metadata, unaccepted licences and drivers needing separate prompts stay manual. The app checks dates and comparable versions when it can match one device and provider. Windows can still offer older drivers. Use **Windows optional updates** to review items independently. Changes made directly in Settings are outside this backup process.

### What the automatic backup covers

Before downloading the selected updates, the app exports third-party driver packages with Windows PnPUtil to a new `%ProgramData%\SalmanIT-Drivers-…` folder. It checks the export exit code and compares each original INF file's SHA-256 digest with the exported INF files. The `packages.json` inventory lists the old packages and versions. This checks the installation instructions for each package. It does not check every binary or guarantee a successful restore.

If the backup fails, the inventory is empty or an INF file is missing, the app stops before installation. Ignore any `.partial` folder. Backups stay on the computer and can use several GB each. Keep a separate copy before resetting Windows. Built-in Windows drivers, vendor apps, settings and firmware are outside this backup. There is no automatic rollback or automatic restart.

If a device stops working, open **Device Manager → device → Properties → Driver → Roll Back Driver** if available. To use the saved packages manually, choose **Update driver → Browse my computer for drivers**, select the backup folder and include subfolders. Windows can decline an older driver. Check the manufacturer's support page if needed.

## Read the results

- **Your 240 Hz display shows 60 Hz.** Open Settings → System → Display → Advanced display. Select the correct monitor. Adapter information can be incomplete on laptops and multi-monitor setups.
- **The game lags.** The router test checks your local connection. The internet test uses 1.1.1.1. Compare results during and outside the problem. An unanswered ICMP probe may mean filtering. The test cannot predict a particular game server’s latency. The DNS time can include cached answers.
- **One game crashes.** Match times to the events listed. Event 41 records an unexpected restart and cannot identify its cause on its own. For a Steam game, open Properties → Installed Files → Verify integrity of game files. Windows repair covers the Windows image and protected system files.
- **The driver list is empty.** Windows Update may have no drivers to offer. Also check the GPU or laptop maker’s site. Optional updates can differ from search results.
- **Storage looks full.** Choose a Steam library to find folders under `steamapps\common`. The largest ten game folders, files and subfolders are displayed. The scan stops after 200,000 items or approximately 90 seconds. It labels partial results and skips links, offline entries and inaccessible locations. Totals are logical sizes and may differ from disk usage.
- **You are cleaning up.** Review every checked category, including Recycle Bin. Other activity can change free space during the operation. If Disk Cleanup is missing, Windows Storage recommendations open without a space comparison.
- **Windows itself is malfunctioning.** Save work, finish updates and restart first. Read the final Windows message in the repair window before pressing a key. An exit code alone cannot establish whether Windows repaired every file.

## Before reinstalling Windows

1. Close your game and wait for any cloud synchronization to finish. Identify its real save folder. Common locations include `Saved Games`, `Documents\My Games`, game-specific AppData folders and `Steam\userdata`. Check each game's documentation. Some games keep progress online.
2. Run **Back up game saves** once for each relevant local folder. Pick a destination on a different drive. The tool copies all regular files in that folder, including settings. It does not automatically discover every game or record empty directories.
3. Look for a new **SalmanIT-Saves** folder containing **files** and **SHA256.txt**. Open the backup and check the expected content. A folder ending in **.partial** is incomplete. Keep the original and resolve the reported error. A checksum confirms the copied bytes only.
4. Run **Back up drivers** separately if you want third-party driver packages. Check the exported INF files. Vendor applications and settings require separate backups.
5. To restore saves, close the game, keep a copy of any current progress and copy the contents of **files** back to the correct save location for that game. Review any cloud synchronization conflict carefully.

The game save tool accepts local folders on fixed or removable drives, outside links and offline cloud locations. Each run allows up to 50,000 files, 10,000 folders and 20 GiB. Very long paths or drive format limits can interrupt a copy. Keep backups private. Neither backup command formats drives or automatically restores files.

## Privacy and scope

The app has no analytics, background services or automatic startup changes. The driver manager requires your confirmation to install drivers. Opening the menu runs no maintenance task. The report omits serial numbers, usernames, network addresses, file paths and event messages. Review any output before sharing, especially file listings.

The network test contacts your default IPv4 gateway and Cloudflare, then asks the system DNS resolver for `store.steampowered.com`. Windows Update, repair, WinGet and the NVIDIA site may use the internet. Selected app installers can make their own connections. No arbitrary package IDs or download scripts are accepted.

## Testing

From a reviewed local checkout on Windows, run the following in Windows PowerShell 5.1 where local scripts are permitted.

```powershell
powershell.exe -NoProfile -STA -File .\tests\Smoke.ps1
```

The suite tests driver selection, missing devices, backup failures, interrupted downloads and mixed installation results with simulated data. It parses the PowerShell scripts, loads both desktop layouts, checks task names, cancellation and ping calculations, then uses disposable files to exercise scanning, backup, changed sources, Unicode paths and overwrite prevention. It avoids live installations, repairs, network probes and disk cleanup. On release/v1.2, an additional Windows job records two 60-second runs of a synthetic Direct3D window with the verified PresentMon binary. It reopens both results, checks the comparison and creates a PNG. It also attempts a public ASUS product page lookup. The **Windows tests** workflow in GitHub Actions runs this suite, including checks for dashboard states, snapshot comparison, report privacy, star ratings, receipt PNG export and the ping graph using sample data. The optional `node tests/Guide.cjs` test simulates the guide controls without opening a browser.

See [the release checklist](docs/TESTING.md) before publishing a stable build.

## References

- [Windows Update Agent](https://learn.microsoft.com/en-us/windows/win32/wua_sdk/searching--downloading--and-installing-updates), [driver inventory](https://learn.microsoft.com/en-us/powershell/module/dism/get-windowsdriver) and [Device Manager code 28](https://learn.microsoft.com/windows-hardware/drivers/install/cm-prob-failed-install)
- [Device Manager recovery](https://support.microsoft.com/en-us/windows/hardware/drivers/update-drivers-through-device-manager-in-windows) and [audio drivers](https://support.microsoft.com/en-us/windows/hardware/audio/update-audio-drivers-in-windows)
- [Microsoft system file repair](https://support.microsoft.com/en-us/windows/experience/backup-recovery/use-the-system-file-checker-tool-to-repair-missing-or-corrupted-system-files) and [Disk Cleanup](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/cleanmgr)
- [Windows Update drivers](https://support.microsoft.com/en-us/windows/hardware/drivers/automatically-get-recommended-and-updated-hardware-drivers) and [PnPUtil](https://learn.microsoft.com/en-us/windows-hardware/drivers/devtest/pnputil-command-syntax)
- [WinGet install options](https://learn.microsoft.com/en-us/windows/package-manager/winget/install) and [NVIDIA App](https://www.nvidia.com/en-us/software/nvidia-app/)
- [Windows restart events](https://learn.microsoft.com/en-us/troubleshoot/windows-server/performance/troubleshoot-unexpected-reboots-system-event-logs) and [Steam file verification](https://help.steampowered.com/en/faqs/view/0C48-FCBD-DA71-93EB/)
- [Execution policies](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_execution_policies?view=powershell-5.1) and [Get-FileHash](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/get-filehash)

[MIT license](LICENSE)
