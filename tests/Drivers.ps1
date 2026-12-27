#requires -Version 5.1
# Offline. No real COM release, elevation, download, driver changes or reboot.
$ErrorActionPreference='Stop'
$Language='en'
. (Join-Path (Split-Path $PSScriptRoot -Parent) 'src/DriverEngine.ps1')
function Verify([bool]$OK,[string]$Message) { if (!$OK) { throw $Message } }
function Expect-DriverFailure([scriptblock]$Action,[string]$Part) {
    $message=''
    try { $null=& $Action } catch { $message=$_.Exception.Message }
    if (!$message -or !$message.Contains($Part)) { throw ('Expected failure  ' + $Part + '   ' + $message) }
}
function New-TestOffer([string]$ID='11111111-1111-1111-1111-111111111111',[string]$Hardware='HDAUDIO\TEST') {
    [pscustomobject]@{
        Title='Example - MEDIA - 2.0.0.0'; Type=2; IsHidden=$false; IsInstalled=$false; IsDownloaded=$false
        DriverHardwareID=$Hardware; DriverProvider='Example'; DriverClass='MEDIA'; DriverModel='Example audio'
        DriverVerDate=[datetime]'2025-02-01'; EulaAccepted=$true
        InstallationBehavior=[pscustomobject]@{CanRequestUserInput=$false;Impact=0}
        Identity=[pscustomobject]@{UpdateID=$ID;RevisionNumber=5}
    }
}
$physical=@(
    [pscustomobject]@{Name='Audio';PNPClass='MEDIA'; DeviceID='A';HardwareID=@('HDAUDIO\TEST');ConfigManagerErrorCode=0;Present=$true}
    [pscustomobject]@{Name='Missing sound';PNPClass='MEDIA'; DeviceID='B';HardwareID=@('HDAUDIO\MISSING');ConfigManagerErrorCode=28;Present=$true}
    [pscustomobject]@{Name='Disabled Bluetooth';PNPClass='Bluetooth';DeviceID='C';ConfigManagerErrorCode=22;Present=$true}
    [pscustomobject]@{Name='USB hub';PNPClass='USB';DeviceID='D';ConfigManagerErrorCode=0;Present=$true}
    [pscustomobject]@{Name='Unplugged';PNPClass='USB';DeviceID='E';ConfigManagerErrorCode=28;Present=$false}
)
$pkg=[pscustomobject]@{DeviceID='A';DriverVersion='1.0.0.0';DriverProviderName='Example';DriverDate=[datetime]'2024-02-01'}
$key1='11111111-1111-1111-1111-111111111111:5'
$key2='22222222-2222-2222-2222-222222222222:5'
Verify (Test-DriverKeys @($key1,$key2)) 'Lost valid IDs.'
foreach ($bad in @('x','',($key1+' '),($key1+';x'),($key1+[char]10),($key1+' /test'))) { Verify (!(Test-DriverKeys @($bad))) 'Bad ID allowed.' }
Verify (!(Test-DriverKeys @($key1,$key1))) 'Duplicate approved ID.'
foreach ($Language in 'en','ar') {
    $devices=@(Get-DeviceRows $physical @($pkg))
    Verify ($devices.Count -eq 4 -and @($devices | Where-Object {$_.Problem}).Count -eq 2) 'Problem count wrong.'
    Verify ($devices[1].Missing -and !$devices[2].Missing -and !$devices[3].Missing) 'Do not label a disabled device or unknown version as missing.'
    Verify ($devices[0].Version -eq '1.0.0.0' -and $devices[0].Tags.Contains('صوت')) 'Audio driver version or search terms missing.'
    Verify ($devices[1].Note.Contains('28')) 'Missing driver code.'
    $u=New-TestOffer
    $v=New-TestOffer '22222222-2222-2222-2222-222222222222' 'HDAUDIO\MISSING'
    $offers=@(Get-DriverOffers @($u,$v) $devices)
    Verify ($offers.Count -eq 2 -and $offers[0].Eligible -and $offers[1].Eligible) 'Valid driver masked.'
    Verify ($offers[0].Detail.Contains('1.0.0.0') -and $offers[1].Detail.Contains('28')) 'Audio version or missing driver match failed.'
    $picked=@(Select-ReviewedDrivers $offers @($key2))
    Verify ($picked.Count -eq 1 -and $picked[0].Key -eq $key2) 'Wrong selection.'
    foreach ($how in 'Firmware','BIOS','Hidden','NotDriver','License','Interactive','Installed','Outdated','UnknownClass','SameVersion') {
        $bad=New-TestOffer
        switch ($how) {
            'Firmware' { $bad.DriverClass='Firmware' }
            'BIOS' { $bad.Title='BIOS update' }
            'Hidden' { $bad.IsHidden=$true }
            'Installed' { $bad.IsInstalled=$true }
            'NotDriver' { $bad.Type=1 }
            'License' { $bad.EulaAccepted=$false }
            'Interactive' { $bad.InstallationBehavior.CanRequestUserInput=$true }
            'Outdated' { $bad.DriverVerDate=[datetime]'2022-04-04' }
            'UnknownClass' { $bad.DriverClass='' }
            'SameVersion' { $bad.Title='Example - MEDIA - 1.0.0.0' }
        }
        Verify (!(Get-DriverOffers @($bad) $devices).Eligible) ('Should be manual  '+$how)
    }
    $v.DriverHardwareID=$u.DriverHardwareID
    Verify (@(Get-DriverOffers @($u,$v) $devices | Where-Object {$_.Eligible}).Count -eq 0) 'Competing offers.'
}
$Language='en'
Expect-DriverFailure { Select-ReviewedDrivers $offers @($key1.Replace(':5',':6')) } 'changed'
$work=Join-Path ([IO.Path]::GetTempPath()) ('Mint-Offline-' + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($work)
try {
    $sample=Join-Path $work 'example.inf'
    [IO.File]::WriteAllText($sample,'Test INF content')
    $hash=(Get-FileHash -LiteralPath $sample -Algorithm SHA256).Hash
    $record=[pscustomobject]@{Name='oem1.inf';SHA256=$hash}
    Confirm-DriverExport $work @($record)
    [IO.File]::WriteAllText($sample,'Incomplete')
    Expect-DriverFailure { Confirm-DriverExport $work @($record) } 'No matching backup'
    Expect-DriverFailure { Confirm-DriverExport $work @() } 'empty'
    & {
        # Exercise real staging and manifest logic with disposable files.
        function New-DriverBackupFolder {
            $f=Join-Path $work 'staged.partial'
            [void][IO.Directory]::CreateDirectory($f)
            return $f
        }
        function Get-BackupInventory { $record }
        function Export-DriverPackages($Destination) { [IO.File]::WriteAllText((Join-Path $Destination 'sample.inf'),'Wrong') }
        Expect-DriverFailure { Backup-DriverStore } 'Backup incomplete'
        Verify (![IO.Directory]::Exists((Join-Path $work 'staged'))) 'Partial backup published.'
        function Export-DriverPackages($Destination) { [IO.File]::WriteAllText((Join-Path $Destination 'sample.inf'),'Test INF content') }
        $done=Backup-DriverStore
        Verify ([IO.File]::Exists((Join-Path $done 'packages.json'))) 'Manifest missing.'
    }
    & {
        $case=@{ Admin=$true; Events=@(); Offline=$false; FailBackup=$false; FailDownload=$false; Busy=$false; Revision=5 }
        function Test-DriverAdmin { $case.Admin }
        function Get-DriverDevices { Get-DeviceRows $physical @($pkg) }
        function New-DriverSession { [pscustomobject]@{Fake=$true} }
        function Assert-DriverServiceReady($Session) { if ($case.Busy) { throw 'Restart first' } }
        function Find-DriverPackages($Session) {
            if ($case.Offline) { throw 'No connection' }
            $one=New-TestOffer
            $one.Identity.RevisionNumber=$case.Revision
            $one
            New-TestOffer '22222222-2222-2222-2222-222222222222' 'HDAUDIO\MISSING'
        }
        function Backup-DriverStore {
            $case.Events+='backup'
            if ($case.FailBackup) { throw 'Backup failed' }
            Join-Path $work 'staged'
        }
        function Receive-DriverPackages($Session,$Updates) {
            $case.Events+='download'
            if ($case.FailDownload) { throw 'Download failed' }
        }
        function Install-DriverPackages($Session,$Updates) {
            $case.Events+='install'
            $case.Installed=@($Updates | ForEach-Object { $_.Identity.UpdateID })
            $result=[pscustomobject]@{ResultCode=3;RebootRequired=$false}
            $result | Add-Member ScriptMethod GetUpdateResult { param($i)
                if ($i -eq 0) { return [pscustomobject]@{ResultCode=2;RebootRequired=$true;HResult=0} }
                return [pscustomobject]@{ResultCode=4;RebootRequired=$false;HResult=-2147024891}
            }
            return $result
        }
        $case.Offline=$true
        $offline=Get-DriverScan @{}
        Verify ($offline.ErrorText -and $offline.Devices.Count -eq 4 -and !$offline.Offers.Count) 'Offline inventory lost.'
        $case.Offline=$false
        $normal=Get-DriverScan @{}
        Verify ($normal.Offers.Count -eq 2 -and !$normal.ErrorText) 'Online scan broken.'
        $case.Admin=$false
        Expect-DriverFailure { Invoke-DriverBatch @($key1) @{} } 'Administrator'
        $case.Admin=$true
        $case.Busy=$true
        Expect-DriverFailure { Invoke-DriverBatch @($key1) @{} } 'Restart first'
        $case.Busy=$false
        $case.Revision=6
        Expect-DriverFailure { Invoke-DriverBatch @($key1) @{} } 'changed'
        Verify (!$case.Events.Count) 'Unexpected write during preflight.'
        $case.Revision=5
        $case.FailBackup=$true
        Expect-DriverFailure { Invoke-DriverBatch @($key1) @{} } 'Backup failed'
        Verify (($case.Events -join ',') -eq 'backup') 'Failed backup did not block download and install.'
        $case.Events=@(); $case.FailBackup=$false; $case.FailDownload=$true
        Expect-DriverFailure { Invoke-DriverBatch @($key1) @{} } 'Download failed'
        Verify (($case.Events -join ',') -eq 'backup,download') 'Failed download did not block install.'
        $case.Events=@(); $case.FailDownload=$false
        $status=@{}
        $batch=Invoke-DriverBatch @($key1,$key2) $status
        Verify (($case.Events -join ',') -eq 'backup,download,install') 'Unexpected order.'
        Verify ($batch.Reboot -and !$batch.Complete -and $batch.Success -eq 1 -and $batch.Rows.Count -eq 2) 'Partial result or reboot hidden.'
        Verify ($batch.Rows[1].Note.Contains('80070005') -and $status.Folder -eq $batch.Folder) 'Lost failure or backup path.'
        $single=Invoke-DriverBatch @($key2) @{}
        Verify ($case.Installed.Count -eq 1 -and $case.Installed[0] -eq $key2.Split(':')[0]) 'An unchecked driver was installed.'
    }
} finally {
    if ([IO.Directory]::Exists($work)) { [IO.Directory]::Delete($work,$true) }
}
# Fake the COM boundary only. Exercise the production search, collection, download and install adapters.
& {
    $mock=@{ Warn=$false; Restart=$false; FailGet=$false; Received=0; Installed=0; Searched='' }
    $cached=New-TestOffer
    $cached.IsDownloaded=$true
    $fresh=New-TestOffer '22222222-2222-2222-2222-222222222222' 'HDAUDIO\MISSING'
    function New-Object([string]$ComObject) {
        if ($ComObject -eq 'Microsoft.Update.SystemInfo') { return [pscustomobject]@{RebootRequired=$mock.Restart} }
        if ($ComObject -eq 'Microsoft.Update.UpdateColl') { return ,([Collections.ArrayList]::new()) }
        throw 'No live COM objects in this test.'
    }
    $fake=[pscustomobject]@{Online=$false; Updates=$null; IsBusy=$false; RebootRequiredBeforeInstallation=$false; AllowSourcePrompts=$true}
    foreach ($method in 'CreateUpdateSearcher','CreateUpdateDownloader','CreateUpdateInstaller') {
        $fake | Add-Member ScriptMethod $method { return $this }
    }
    $fake | Add-Member ScriptMethod Search { param($Query)
        $mock.Searched=$Query
        $warnings=@()
        if ($mock.Warn) { $warnings=@('Incomplete') }
        [pscustomobject]@{ResultCode=2; Warnings=$warnings; Updates=@($cached,$fresh)}
    }
    $fake | Add-Member ScriptMethod Download {
        $mock.Received=$this.Updates.Count
        if (!$mock.FailGet) { foreach ($entry in $this.Updates) { $entry.IsDownloaded=$true } }
        $r=[pscustomobject]@{ResultCode=2}
        $r | Add-Member ScriptMethod GetUpdateResult {param($index)
            if ($mock.FailGet) { return [pscustomobject]@{ResultCode=4;HResult=-2147024891} }
            [pscustomobject]@{ResultCode=2; HResult=0}
        }
        return $r
    }
    $fake | Add-Member ScriptMethod Install {
        $mock.Installed=$this.Updates.Count
        [pscustomobject]@{ResultCode=2}
    }
    $mock.Warn=$true
    Expect-DriverFailure { Find-DriverPackages $fake } 'incomplete'
    $mock.Warn=$false
    $items=@(Find-DriverPackages $fake)
    Verify ($fake.Online -and $mock.Searched -eq "IsInstalled=0 and IsHidden=0 and Type='Driver'" -and $items.Count -eq 2) 'Invalid driver search.'
    $mock.Restart=$true
    Expect-DriverFailure { Assert-DriverServiceReady $fake } 'Restart'
    $mock.Restart=$false
    Assert-DriverServiceReady $fake
    $mock.FailGet=$true
    Expect-DriverFailure { Receive-DriverPackages $fake $items } 'Download failed'
    $mock.FailGet=$false
    Receive-DriverPackages $fake $items
    Verify ($mock.Received -eq 1 -and $items[1].IsDownloaded) 'Wrong download list.'
    $fake.IsBusy=$true
    Expect-DriverFailure { Install-DriverPackages $fake $items } 'busy'
    Verify ($mock.Installed -eq 0) 'Busy installer was used.'
    $fake.IsBusy=$false
    $run=Install-DriverPackages $fake $items
    Verify ($mock.Installed -eq 2 -and $run.ResultCode -eq 2 -and !$fake.AllowSourcePrompts) 'Installer collection missing.'
}
'Offline driver checks passed. No driver operations were performed.'
