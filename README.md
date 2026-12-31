# Salman’s Unpaid IT Department · v1.2

*Ticket closed. Coffee pending.*

[العربية](README.ar.md) · [Step-by-step guide](docs/Salmans-IT-Guide-Mint-v1.2.html) · [Testing](#testing) · [License](LICENSE)

One menu for 17 common gaming PC tasks on Windows 11. The app opens in English. Select **العربية** at the top for Arabic. You can switch back with **English**.

**v1.2.0-beta.1 · Gaming & Drivers Edition · Test build**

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

## First run

**Preview download** — Use the ZIP above while v1.2 is in testing. The GitHub branch ZIP may have a different filename and an extra outer folder. Open the folder containing `START-HERE.cmd`.

1. **If PowerShell says `HelpDesk.ps1` is not digitally signed**, review the files and their source first. Only if you trust the download and your device permits it, right-click the original ZIP in Downloads and open **Properties → General**. If **Unblock** appears, tick it, then choose **Apply → OK**. [See the picture](docs/walkthrough/Windows-ZIP-Help.png).
2. Right-click **Salmans-Unpaid-IT-Department-Mint-v1.2.zip** and select **Extract All**. If you extracted it before, choose a **new folder**. Click **Extract**. Open the new folder and keep the files together.
3. Check the source and review the included scripts. Double-click **START-HERE.cmd** from your usual account. Windows may hide the extension and show **START-HERE**. Leave the black window open while using the app.
4. Select **My PC specs** and click **Show my specs**. This displays information without changing your PC.
5. Pick a different task from the side menu whenever you like. Selecting a task only shows its instructions. Read them before clicking the mint-colored action button.

Open **[Salmans-IT-Guide-Mint-v1.2.html](docs/Salmans-IT-Guide-Mint-v1.2.html)** in your browser for the exact buttons to press. The guide works offline and cannot run anything on your computer.

> This preview still needs hands-on testing on a Windows 11 PC. Keep an independent copy of important files. Check every backup before formatting a drive.

## Your free invoice

1. Try **My PC specs → Show my specs**, then select **Invoice · 0 QAR** at the top. Before the first task you can open a sample.
2. Pick any of the five stars for a reply from Salman. Try a different star whenever you like.
3. Select **I owe you a coffee** to close the ticket. Choose **Save invoice** and pick a folder for a new PNG. Save before the next task starts a fresh ticket.

Each tool appears once per ticket. A tool name records a visit, not proof of a repair or an installation. Ratings and coffee are local jokes. No money, messages or reviews leave the app. The ticket disappears when you close the app unless you save its picture.

## Five new tools and startup help

Open **Health & support** in the side menu. Pick a tool and press the mint button. Choosing a tool alone makes no changes.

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

The suite tests driver selection, missing devices, backup failures, interrupted downloads and mixed installation results with simulated data. It parses the PowerShell scripts, loads both desktop layouts, checks task names, cancellation and ping calculations, then uses disposable files to exercise scanning, backup, changed sources, Unicode paths and overwrite prevention. It avoids live installations, repairs, network probes and disk cleanup. The **Windows offline checks** workflow in GitHub Actions runs this suite, including checks for dashboard states, snapshot comparison, report privacy, star ratings, receipt PNG export and the ping graph using sample data. The optional `node tests/Guide.cjs` test simulates the guide controls without opening a browser.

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
