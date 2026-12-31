#requires -Version 5.1
# Loaded by DriverManager and its private worker. Nothing installs on load.
# The host supplies Language (en or ar). COM objects stay in the worker that created them.
function Get-DText([string]$English,[string]$Arabic) {
    if ($Language -eq 'ar') { return $Arabic }
    return $English
}

. (Join-Path $PSScriptRoot 'DeviceSources.ps1')

function Test-DriverAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    try {
        $principal = [Security.Principal.WindowsPrincipal]::new($identity)
        return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    } finally { $identity.Dispose() }
}

function Get-DeviceRows($Devices, $Packages) {
    $drivers = @{}
    foreach ($d in $Packages) {
        if ($d.DeviceID -and (!$drivers.ContainsKey($d.DeviceID) -or $d.DriverVersion)) { $drivers[$d.DeviceID]=$d }
    }
    foreach ($p in $Devices) {
        if ($p.Present -eq $false -or $p.ConfigManagerErrorCode -eq 45) { continue }
        $d = $drivers[[string]$p.DeviceID]
        $code = $p.ConfigManagerErrorCode
        $missing = ($code -eq 28)
        $problem = ($null -ne $code -and $code -ne 0)
        $name = [string]$p.Name
        if (!$name) { $name = [string]$p.Description }
        if (!$name) { $name = Get-DText 'Unidentified device' 'جهاز غير معروف' }
        $class = [string]$p.PNPClass
        $version = [string]$d.DriverVersion
        $provider = [string]$d.DriverProviderName
        $status = ''
        if ($missing) {
            $version = ''
            $status = Get-DText 'Missing driver (code 28)' 'التعريف غير مثبّت (رمز 28)'
        } elseif ($code -eq 22) {
            $status = Get-DText 'Disabled (code 22)' 'الجهاز معطّل (رمز 22)'
        } elseif ($problem) {
            $status = (Get-DText 'Device Manager code {0}' 'رمز إدارة الأجهزة {0}') -f $code
        }
        $detail = if ($version) { (Get-DText 'Installed  {0}' 'الإصدار الحالي  ‎{0}‎') -f $version }
                  elseif ($missing) { @($p.HardwareID)[0] }
                  else { Get-DText 'Version unavailable' 'الإصدار غير متوفر' }
        $group=Get-DeviceGroup $class $name
        $tags = switch ($group) {
            Audio {'audio sound speaker mic صوت سماعة ميكروفون'}
            Graphics {'display GPU graphics كرت شاشة'}
            WiFi {'network wifi wi-fi wireless شبكة واي فاي'}
            Ethernet {'network ethernet LAN شبكة سلكية'}
            Bluetooth {'bluetooth بلوتوث'}
            Chipset {'chipset طقم الرقاقات'}
            default {if ($class -eq 'USB') {'usb يو اس بي'}}
        }
        [pscustomobject]@{
            Group=$group; Secondary=(Test-SecondaryDevice $p)
            Title=$name; Version=$version; Provider=$provider; Class=$class
            Detail=(@($class,$provider,$detail) | Where-Object { $_ }) -join '   ·   '
            Note=$status; Tags=($tags -join ' '); Problem=$problem; Missing=$missing
            Hardware=@($p.HardwareID); Compatible=@($p.CompatibleID); Date=$d.DriverDate
        }
    }
}

function Get-DriverDevices {
    $devs = @(Get-CimInstance -ClassName Win32_PnPEntity -ErrorAction Stop)
    $pkgs = @(Get-CimInstance -ClassName Win32_PnPSignedDriver -ErrorAction Stop)
    if (!$devs.Count) { throw (Get-DText 'No device inventory returned.' 'تعذّر الحصول على قائمة الأجهزة.') }
    $rows = @(Get-DeviceRows $devs $pkgs)
    if (!$rows.Count) { throw (Get-DText 'Windows did not return any present devices.' 'لم يعرض ويندوز أي جهاز متصل.') }
    $rows | Sort-Object -Property @{Expression='Missing';Descending=$true}, @{Expression='Problem';Descending=$true}, Title
}

function Test-DriverKeys([string[]]$Keys) {
    if (!$Keys.Count -or ($Keys -join ',').Length -gt 28000) { return $false }
    $seen = @{}
    foreach ($key in $Keys) {
        if ($key -notmatch '\A[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}:[0-9]{1,10}\z' -or $seen[$key]) { return $false }
        $seen[$key]=$true
    }
    return $true
}

function Get-OfferBlock($Item, $Match) {
    # Only Microsoft Update Agent driver offers. Unknown or ambiguous cases stay manual.
    if ($Item.Type -ne 2 -or $Item.IsHidden -ne $false -or $Item.IsInstalled -ne $false) {
        return (Get-DText 'Unavailable' 'غير متاح')
    }
    $description = @($Item.Title,$Item.DriverClass,$Item.DriverModel,$Item.DriverHardwareID) -join ' '
    if ($description -match '(?i)firmware|\bUEFI\b|\bBIOS\b|UEFI\\|برامج ثابتة|برنامج ثابت' -or $Match.Class -eq 'Firmware') {
        return (Get-DText 'Firmware or BIOS. Check the device maker.' 'برنامج ثابت أو BIOS. راجع الشركة المصنّعة.')
    }
    if (!$Item.DriverClass -or !$Item.DriverHardwareID -or !$Item.Title) {
        return (Get-DText 'Incomplete device details' 'بيانات الجهاز غير مكتملة')
    }
    if ($Item.EulaAccepted -ne $true) { return (Get-DText 'Review the licence in Windows Update.' 'راجع الترخيص في تحديثات ويندوز.') }
    if ($Item.InstallationBehavior.CanRequestUserInput -ne $false -or $Item.InstallationBehavior.Impact -eq 2) {
        return (Get-DText 'Needs a separate installation' 'يحتاج تثبيت منفصل')
    }
    if ($Match -and $Match.Version -and $Match.Provider -and $Match.Provider -eq $Item.DriverProvider -and $Match.Class -eq $Item.DriverClass) {
        if ($Item.DriverVerDate -and $Match.Date -and ([datetime]$Item.DriverVerDate).Date -lt ([datetime]$Match.Date).Date) {
            return (Get-DText 'Older driver date' 'تاريخ التعريف أقدم')
        }
        if ($Item.Title -match '(?:^|\s)(\d+(?:\.\d+){1,3})\s*$') {
            $offered = $Matches[1] -as [version]
            $installed = $Match.Version -as [version]
            if ($offered -and $installed -and $offered -le $installed) {
                return (Get-DText 'Same or older version' 'نفس الإصدار أو أقدم')
            }
        }
    }
    return ''
}

function Get-DriverOffers($Updates, $Devices) {
    $seen = @{}
    $offers = foreach ($u in $Updates) {
        $key = '{0}:{1}' -f $u.Identity.UpdateID,$u.Identity.RevisionNumber
        if (!(Test-DriverKeys @($key)) -or $seen[$key]) { throw (Get-DText 'Invalid update identity. Scan again.' 'تعذّر التحقق من هوية التحديث. أعد الفحص.') }
        $seen[$key] = $true
        $hw = [string]$u.DriverHardwareID
        $hits = @($Devices | Where-Object { $hw -and $_.Hardware -contains $hw })
        if (!$hits.Count) { $hits = @($Devices | Where-Object { $hw -and $_.Compatible -contains $hw }) }
        $device = if ($hits.Count -eq 1) { $hits[0] } else { $null }
        $reason = Get-OfferBlock $u $device
        if (!$reason -and @($hits | Where-Object { $_.Class -eq 'Firmware' }).Count) {
            $reason = Get-DText 'Firmware' 'برنامج ثابت'
        }
        $current = ''
        if ($device -and $device.Class -eq $u.DriverClass -and $device.Version) {
            $current = (Get-DText 'Installed  {0}' 'الإصدار الحالي  ‎{0}‎') -f $device.Version
        } elseif ($device.Missing) { $current = $device.Note }
        $model = if ($device) { $device.Title } else { $u.DriverModel }
        [pscustomobject]@{
            Title=([string]$u.Title -replace '[\r\n]+',' '); Key=$key
            Detail=(@($model,$u.DriverClass,$current) | Where-Object { $_ }) -join '   ·   '
            HardwareKey=($hw + '|' + $u.DriverClass); Reason=$reason
            Note=''; Eligible=$false; Tags=$device.Tags
        }
    }
    $counts = @{}
    foreach ($offer in $offers) { if (!$offer.Reason) { $counts[$offer.HardwareKey]++ } }
    foreach ($offer in $offers) {
        if (!$offer.Reason -and $counts[$offer.HardwareKey] -gt 1) {
            $offer.Reason = Get-DText 'Several offers for this device. Choose in Windows.' 'فيه أكثر من تعريف للجهاز. اختر من ويندوز.'
        }
        $offer.Eligible = !$offer.Reason
        $offer.Note = if ($offer.Eligible) { Get-DText 'Ready for review' 'جاهز للمراجعة' }
                      else { (Get-DText 'Manual' 'يدوي') + '   ·   ' + $offer.Reason }
        $offer
    }
}

function New-DriverSession {
    $session = New-Object -ComObject Microsoft.Update.Session
    $session.ClientApplicationID = 'Salman IT - Driver Manager'
    return $session
}

function Find-DriverPackages($Session) {
    $search = $Session.CreateUpdateSearcher()
    $search.Online = $true
    $found = $search.Search("IsInstalled=0 and IsHidden=0 and Type='Driver'")
    if (!$found -or $null -eq $found.Updates -or $found.ResultCode -ne 2 -or $found.Warnings.Count -gt 0) {
        throw (Get-DText 'Windows Update returned incomplete results. Try again.' 'نتائج تحديثات ويندوز غير مكتملة. أعد الفحص.')
    }
    foreach ($u in $found.Updates) { $u }
}

function Get-DriverScan([hashtable]$ProgressState) {
    $devices=@(); $offers=@(); $problem=''
    $ProgressState.Status = Get-DText 'Reading devices and installed versions…' 'جارٍ فحص الأجهزة والإصدارات المثبّتة…'
    try {
        $devices = @(Get-DriverDevices)
        $ProgressState.Status = Get-DText 'Checking Windows Update. This may take a few minutes…' 'جارٍ البحث في تحديثات ويندوز. قد يأخذ الفحص بضع دقائق…'
        $session = New-DriverSession
        $updates = @(Find-DriverPackages $session)
        $offers = @(Get-DriverOffers $updates $devices)
    } catch {
        $offers = @()
        $problem = (Get-DText 'Scan incomplete. ' 'الفحص غير مكتمل. ') + $_.Exception.Message
    }
    [pscustomobject]@{ Devices=$devices; Offers=$offers; ErrorText=$problem; Machine=(Get-DriverMachine) }
}

function Select-ReviewedDrivers($Offers, [string[]]$Keys) {
    if (!(Test-DriverKeys $Keys)) { throw (Get-DText 'Invalid selection.' 'الاختيار غير صالح.') }
    $available=@{}
    foreach ($o in $Offers) { if ($o.Eligible) { $available[$o.Key]=$o } }
    foreach ($key in $Keys) {
        if (!$available.ContainsKey($key)) { throw (Get-DText 'The available drivers changed. Close this window and scan again.' 'تغيّرت التعريفات المتاحة. أغلق النافذة وأعد الفحص.') }
    }
    foreach ($key in $Keys) { $available[$key] }
}

function New-DriverBackupFolder {
    $root = [Environment]::GetFolderPath('CommonApplicationData')
    if (!$root -or ([IO.File]::GetAttributes($root) -band [IO.FileAttributes]::ReparsePoint)) {
        throw (Get-DText 'Cannot use the Windows ProgramData folder.' 'تعذّر استخدام مجلد ProgramData.')
    }
    $leaf = 'SalmanIT-Drivers-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N').Substring(0,12)
    $target = Join-Path $root $leaf
    $temp = $target + '.partial'
    if ([IO.Directory]::Exists($temp) -or [IO.Directory]::Exists($target)) { throw 'Duplicate backup directory.' }
    # Only administrators and SYSTEM may write the backup. Ordinary users can read it.
    $acl = [Security.AccessControl.DirectorySecurity]::new()
    $acl.SetAccessRuleProtection($true,$false)
    foreach ($id in @('S-1-5-18','S-1-5-32-544','S-1-5-32-545')) {
        $sid = [Security.Principal.SecurityIdentifier]::new($id)
        $rights = if ($id -eq 'S-1-5-32-545') { 'ReadAndExecute' } else { 'FullControl' }
        $rule = [Security.AccessControl.FileSystemAccessRule]::new($sid,$rights,'ContainerInherit,ObjectInherit','None','Allow')
        $acl.AddAccessRule($rule)
    }
    [void][IO.Directory]::CreateDirectory($temp,$acl)
    return $temp
}

function Get-BackupInventory {
    $store = @(Get-WindowsDriver -Online -ErrorAction Stop)
    if (!$store.Count) { throw (Get-DText 'No third-party packages to verify.' 'لا توجد حزم خارجية يمكن التحقق منها.') }
    foreach ($package in $store) {
        $file = [string]$package.OriginalFileName
        if (!$file -or ![IO.File]::Exists($file)) {
            if ($package.Driver -notmatch '^oem\d+\.inf$') { throw 'Invalid driver store record.' }
            $file = Join-Path ([Environment]::GetFolderPath('Windows')) ('INF\' + $package.Driver)
        }
        $digest = (Get-FileHash -LiteralPath $file -Algorithm SHA256 -ErrorAction Stop).Hash
        if (!$digest) { throw 'Unreadable driver INF.' }
        [pscustomobject]@{ Name=$package.Driver; Provider=$package.ProviderName; Version=[string]$package.Version; SHA256=$digest }
    }
}

function Export-DriverPackages([string]$Destination) {
    $util = Join-Path ([Environment]::SystemDirectory) 'pnputil.exe'
    $proc = Start-Process -FilePath $util -WorkingDirectory ([Environment]::SystemDirectory) -ArgumentList ('/export-driver * "' + $Destination + '"') -PassThru -Wait -NoNewWindow
    if ($proc.ExitCode -ne 0) { throw ('PnPUtil  ' + $proc.ExitCode) }
}

function Confirm-DriverExport([string]$Folder, $Inventory) {
    if (!$Inventory) { throw (Get-DText 'Driver inventory is empty.' 'قائمة التعريفات فارغة.') }
    $found = @{}
    foreach ($inf in @(Get-ChildItem -LiteralPath $Folder -Recurse -File -Filter '*.inf' -ErrorAction Stop)) {
        if (!$inf.Length) { throw (Get-DText 'An exported INF file is empty.' 'أحد ملفات INF فارغ.') }
        $digest = (Get-FileHash -LiteralPath $inf.FullName -Algorithm SHA256 -ErrorAction Stop).Hash
        if ($digest) { $found[$digest]=$true }
    }
    foreach ($package in $Inventory) {
        if (!$package.SHA256 -or !$found[$package.SHA256]) {
            throw ((Get-DText 'No matching backup for ' 'لم يتم العثور على نسخة مطابقة لـ ') + $package.Name)
        }
    }
}

function Backup-DriverStore {
    $temp = New-DriverBackupFolder
    $final = $temp.Substring(0,$temp.Length-'.partial'.Length)
    try {
        $packages = @(Get-BackupInventory)
        if (!$packages.Count) { throw (Get-DText 'No driver packages found.' 'لم يتم العثور على حزم تعريفات.') }
        Export-DriverPackages $temp
        Confirm-DriverExport $temp $packages
        $manifest = ConvertTo-Json -InputObject $packages -Depth 4
        [IO.File]::WriteAllText((Join-Path $temp 'packages.json'),$manifest,[Text.Encoding]::UTF8)
        [IO.Directory]::Move($temp,$final)
        return $final
    } catch {
        $warning = Get-DText 'Backup incomplete. Installation stopped.' 'النسخة الاحتياطية غير مكتملة. توقف التثبيت.'
        throw ($warning + ' ' + $_.Exception.Message + '  ' + $temp)
    }
}

function Assert-DriverServiceReady($Session) {
    $probe = $Session.CreateUpdateInstaller()
    if ($probe.IsBusy -ne $false) { throw (Get-DText 'Windows is busy installing updates. Try later.' 'ويندوز يثبّت تحديثات أخرى. حاول لاحقاً.') }
    if ($probe.RebootRequiredBeforeInstallation -ne $false -or (New-Object -ComObject Microsoft.Update.SystemInfo).RebootRequired) {
        throw (Get-DText 'Restart Windows and scan again first.' 'أعد تشغيل ويندوز ثم أعد الفحص أولاً.')
    }
}

function New-DriverCollection($Updates) {
    $collection = New-Object -ComObject Microsoft.Update.UpdateColl
    foreach ($u in $Updates) { [void]$collection.Add($u) }
    return ,$collection
}

function Receive-DriverPackages($Session, $Updates) {
    $pending = @($Updates | Where-Object { !$_.IsDownloaded })
    if (!$pending.Count) { return }
    $downloader = $Session.CreateUpdateDownloader()
    $downloader.Updates = New-DriverCollection $pending
    $outcome = $downloader.Download()
    for ($i=0; $i -lt $pending.Count; $i++) {
        $item=$outcome.GetUpdateResult($i)
        if ($item.ResultCode -ne 2 -or !$pending[$i].IsDownloaded) {
            throw ((Get-DText 'Download failed. ' 'تعذّر التحميل. ') + $pending[$i].Title + ('  (0x{0:X8})' -f $item.HResult))
        }
    }
    if ($outcome.ResultCode -ne 2) { throw (Get-DText 'Download incomplete.' 'التحميل غير مكتمل.') }
}

function Install-DriverPackages($Session, $Updates) {
    $installer = $Session.CreateUpdateInstaller()
    $installer.AllowSourcePrompts=$false
    $installer.Updates = New-DriverCollection $Updates
    if ($installer.IsBusy -ne $false -or $installer.RebootRequiredBeforeInstallation -ne $false) {
        throw (Get-DText 'Windows is busy or needs a restart.' 'ويندوز مشغول أو يحتاج إعادة تشغيل.')
    }
    return $installer.Install()
}

function Get-DriverOutcomes($Updates,$Result,[string]$Folder) {
    $reboot = [bool]$Result.RebootRequired
    $success = 0
    $rows = @(for ($i=0; $i -lt $Updates.Count; $i++) {
        $one = $Result.GetUpdateResult($i)
        if ($one.RebootRequired) { $reboot=$true }
        if ($one.ResultCode -eq 2) {
            $success++
            $note=Get-DText 'Installed' 'تم التثبيت'
        } else {
            $note = switch ($one.ResultCode) {
                3 { Get-DText 'Completed with errors' 'اكتمل مع أخطاء' }
                4 { Get-DText 'Failed' 'فشل التثبيت' }
                5 { Get-DText 'Cancelled' 'تم الإلغاء' }
                default { Get-DText 'Installation unconfirmed' 'لم يتم تأكيد التثبيت' }
            }
            $note += ('   (0x{0:X8})' -f $one.HResult)
        }
        [pscustomobject]@{Title=$Updates[$i].Title; Note=$note; Detail='' }
    })
    $msg = (Get-DText '{0} of {1} installed.' 'تم تثبيت {0} من {1}.') -f $success,$Updates.Count
    if ($Result.ResultCode -ne 2 -or $success -ne $Updates.Count) { $msg += Get-DText ' Review the results below.' ' راجع النتائج أدناه.' }
    if ($reboot) { $msg += Get-DText ' Save your work and restart Windows.' ' احفظ شغلك وأعد تشغيل ويندوز.' }
    else { $msg += Get-DText ' Scan again to check versions.' ' أعد الفحص لمراجعة الإصدارات.' }
    [pscustomobject]@{Message=$msg; Rows=$rows; Folder=$Folder; Reboot=$reboot; Success=$success; Complete=($Result.ResultCode -eq 2 -and $success -eq $Updates.Count)}
}

function Invoke-DriverBatch([string[]]$Keys,[hashtable]$ProgressState) {
    if (!(Test-DriverAdmin) -or !(Test-DriverKeys $Keys)) { throw (Get-DText 'Administrator approval and a valid selection are required.' 'تحتاج موافقة المسؤول واختيار تعريفات صالحة.') }
    $ProgressState.Status=Get-DText 'Checking the selected updates again…' 'جارٍ التحقق من التحديثات المختارة…'
    $session=New-DriverSession
    Assert-DriverServiceReady $session
    $devices=@(Get-DriverDevices)
    $available=@(Find-DriverPackages $session)
    $offers=@(Get-DriverOffers $available $devices)
    $approved=@(Select-ReviewedDrivers $offers $Keys)
    $lookup=@{}
    foreach ($item in $available) { $lookup[('{0}:{1}' -f $item.Identity.UpdateID,$item.Identity.RevisionNumber)]=$item }
    $batch=@(foreach ($offer in $approved) { $lookup[$offer.Key] })
    if (!$batch.Count -or $batch.Count -ne $Keys.Count) { throw (Get-DText 'Selection changed.' 'تغيّر الاختيار.') }
    $ProgressState.Status=Get-DText 'Backing up and checking your current driver packages…' 'جارٍ نسخ حزم التعريفات الحالية والتحقق منها…'
    $folder=Backup-DriverStore
    if (!$folder -or ![IO.File]::Exists((Join-Path $folder 'packages.json'))) {
        throw (Get-DText 'Backup missing. Installation stopped.' 'النسخة الاحتياطية مفقودة. توقف التثبيت.')
    }
    $ProgressState.Folder=$folder
    $ProgressState.Status=Get-DText 'Backup checked. Downloading selected drivers…' 'تم التحقق من النسخة. جارٍ تحميل التعريفات المختارة…'
    Receive-DriverPackages $session $batch
    Assert-DriverServiceReady $session
    $ProgressState.Status=Get-DText 'Installing drivers. Keep the PC on. The screen may flicker.' 'جارٍ تثبيت التعريفات. لا تطفئ الجهاز. قد تومض الشاشة.'
    $ProgressState.InstallStarted=$true
    $result=Install-DriverPackages $session $batch
    Get-DriverOutcomes $batch $result $folder
}
