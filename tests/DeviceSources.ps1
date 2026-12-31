#requires -Version 5.1
$ErrorActionPreference='Stop'
. (Join-Path (Split-Path $PSScriptRoot -Parent) 'src/DriverEngine.ps1')
function Expect-True($Test,[string]$Why) { if (!$Test) {throw $Why} }
$board='ROG STRIX X870-A GAMING WIFI'
$fixture="<title>$board</title><div>Intel I226 LAN driver V2.1.5.10 for Windows 11 64-bit.</div> Version 2.1.5.10 5 MB 2026/03/31 <span>MTK WiFi Driver V5.7.0.6054</span> 23 MB 2026/07/16 MTK Bluetooth Driver V1.1147.0.610 for Windows 11 64-bit. 2026/07/16 Realtek USB Audio Driver v6.3.9600.2393 for windows 10/11 64-bit. 2025/03/04"
$devices=@(
    @{Name='AMD High Definition Audio Device';PNPClass='MEDIA';HardwareID='HDAUDIO\VEN_1002';DeviceID='AA'}
    @{Name='ASMedia USB 3.20 eXtensible Host Controller';PNPClass='USB';DeviceID='X'}
    @{Name='MediaTek Bluetooth Adapter';PNPClass='Bluetooth';HardwareID='USB\VID_0E8D&PID_0001';DeviceID='B'}
    @{Name='MediaTek Wi-Fi 7 MT7925 Wireless LAN Card';PNPClass='Net';HardwareID='PCI\VEN_14C3&DEV_7925';DeviceID='W'}
    @{Name='Intel(R) Ethernet Controller I226-V';PNPClass='Net';HardwareID='PCI\VEN_8086&DEV_125C';DeviceID='N'}
    @{Name='Microsoft Kernel Debug Network Adapter';PNPClass='Net';DeviceID='ROOT\DEBUG'}
    @{Name='Realtek USB Audio';PNPClass='MEDIA';HardwareID='USB\VID_0BDA';DeviceID='R'}
)
$packages=@(
    @{DeviceID='N';DriverProviderName='Intel';DriverVersion='2.1.5.15'}
    @{DeviceID='AA';DriverProviderName='AMD';DriverVersion='10.0.1.42'}
    @{DeviceID='B';DriverProviderName='Mediatek Inc.';DriverVersion='26.40.3.71'}
    @{DeviceID='W';DriverProviderName='MediaTek';DriverVersion='26.40.3.71'}
    @{DeviceID='R';DriverProviderName='Realtek';DriverVersion='6.3.9600.2392'}
)
foreach ($Language in 'en','ar') {
    $m=Get-SourceModel 'ASUSTeK' $board '' 'Microsoft Windows 11 Home'
    Expect-True ($m.Code -eq 'X870-A' -and $m.Url -like 'https://www.asus.com/supportonly/*') 'Board routing'
    Expect-True (!(Get-SourceModel 'ASUS' ($board+' II') '' '').Code) 'Reject similar model'
    Expect-True ((Get-SourceModel 'ASUS' '' 'ROG Strix G614JV_G614JV' '').Code -eq 'G614JV') 'Laptop'
    $all=@(Get-DeviceRows $devices $packages)
    Expect-True (@(Get-FocusedDevices $all '' '' $false).Count -eq 5) 'Virtual filter'
    Expect-True (@(Get-FocusedDevices $all 'audio' '' $true).Count -eq 2) 'ASMedia USB must not appear in audio'
    Expect-True (@(Get-FocusedDevices $all 'network' '' $false).Count -eq 2) 'Network grouping'
    Expect-True (@(Get-FocusedDevices $all '' 'Bluetooth' $false).Count -eq 1) 'Bluetooth grouping'
    $idx=ConvertFrom-BoardPage $fixture $board
    Expect-True ($idx.Count -eq 4) 'ASUS page parser'
    $evaluated=@(Get-SourceRows $all $m $idx $true)
    Expect-True (($evaluated.Verdict -join ',') -eq 'Unknown,Unknown,Unknown,Older,Higher') 'Avoid false upgrade or downgrade'
    Expect-True (!$evaluated[0].Detail.Contains('6.3.9600')) 'AMD and Realtek must be separate'
    Expect-True (!@($evaluated | Where-Object {$_.Eligible -or $_.Key}).Count) 'Never queue a web listing'
    Expect-True (!@(Get-SourceRows $all $m $idx $false | Where-Object {$_.Verdict -ne 'Unknown'}).Count) 'Missing or offline source'
    $wrong=$false
    try {$null=ConvertFrom-BoardPage $fixture 'UNRELATED MODEL'} catch {$wrong=$true}
    Expect-True $wrong 'Reject unrelated page'
    Expect-True ((Get-VersionState '1.1.1.0' '1.1.1.0') -eq 'Equal' -and (Get-VersionState '1.2' '1.2.3.4') -eq 'Unknown') 'Version parsing'
}
'Driver source checks passed in English and Arabic. No network or driver changes.'
