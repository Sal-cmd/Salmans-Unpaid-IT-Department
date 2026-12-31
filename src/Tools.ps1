#requires -Version 5.1
# Shared task engine for the desktop window and direct commands.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Task,
    [ValidateSet('en','ar')][string]$Language = 'en',
    [switch]$AsUI
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$system = [Environment]::SystemDirectory
. (Join-Path $PSScriptRoot 'Files.ps1')

function Get-Text([string]$English, [string]$Arabic) {
    if ($Language -eq 'ar') { return $Arabic }
    return $English
}

function Get-BrandName {
    Get-Text "Salman’s Unpaid IT Department" 'قسم سلمان للدعم الفني بدون راتب'
}

function New-Owner {
    Add-Type -AssemblyName System.Windows.Forms
    $owner = New-Object Windows.Forms.Form
    $owner.ShowInTaskbar = $false
    $owner.Opacity = 0
    $owner.TopMost = $true
    $owner.Show()
    return $owner
}

function Confirm-Task([string]$Text) {
    $owner = New-Owner
    try {
        $opts = [Windows.Forms.MessageBoxOptions]0
        if ($Language -eq 'ar') { $opts = [Windows.Forms.MessageBoxOptions]'RtlReading, RightAlign' }
        $reply = [Windows.Forms.MessageBox]::Show($owner,$Text,(Get-BrandName),'YesNo','Question','Button2',$opts)
        return ($reply -eq [Windows.Forms.DialogResult]::Yes)
    } finally { $owner.Dispose() }
}

function Pick-Folder([string]$Prompt, [bool]$AllowNew = $false) {
    $owner = New-Owner
    $picker = New-Object Windows.Forms.FolderBrowserDialog
    try {
        $picker.Description = $Prompt
        $picker.ShowNewFolderButton = $AllowNew
        $picker.SelectedPath = [Environment]::GetFolderPath('UserProfile')
        if ($picker.ShowDialog($owner) -eq 'OK') { return (Resolve-LocalFolder $picker.SelectedPath) }
    } finally { $picker.Dispose(); $owner.Dispose() }
}

function Show-Cancelled {
    if ($AsUI) { Write-Information 'Cancelled' -Tags 'SalmanCancelled' }
    Get-Text 'Cancelled. No task started.' 'تم الإلغاء. لم تبدأ العملية.' }
function Format-Heading([string]$Text) { return ("{0}    {1}" -f '●',$Text) }

function Get-PCInfo([switch]$Detailed) {
    $cpu = Get-CimInstance -ClassName Win32_Processor | Select-Object -First 1
    $pc = Get-CimInstance -ClassName Win32_ComputerSystem
    $disk = [IO.DriveInfo]::new($env:SystemDrive)
    Format-Heading (Get-Text 'System' 'النظام')
    (Get-Text 'Processor (CPU)' 'المعالج') + '    ' + $cpu.Name.Trim()
    (Get-Text 'Memory (RAM)    {0:N1} GiB' 'الذاكرة العشوائية    {0:N1} جيجابايت') -f ($pc.TotalPhysicalMemory / 1GB)
    if ($Detailed) {
        $os = Get-CimInstance -ClassName Win32_OperatingSystem
        (Get-Text 'Windows    {0}  /  {1}  /  {2}' 'نظام التشغيل    {0}  /  {1}  /  {2}') -f $os.Caption,$os.BuildNumber,$os.OSArchitecture
        '       ' + (Get-Text 'Uptime in hours' 'ساعات التشغيل') + ('  {0:N1}' -f ((Get-Date) - $os.LastBootUpTime).TotalHours)
        try {
            $mb = Get-CimInstance -ClassName Win32_BaseBoard | Select-Object -First 1
            (Get-Text 'Motherboard    {0}  {1}' 'اللوحة الأم    {0}  {1}') -f $mb.Manufacturer,$mb.Product
            (Get-Text 'BIOS version' 'إصدار البيوس') + '    ' + (Get-CimInstance -ClassName Win32_BIOS | Select-Object -First 1).SMBIOSBIOSVersion
            foreach ($slot in (Get-CimInstance -ClassName Win32_PhysicalMemory)) {
                (Get-Text 'Memory stick    {0:N1} GiB  /  {1} MHz' 'شريحة الذاكرة    {0:N1} جيجابايت  /  {1} ميجاهرتز') -f ($slot.Capacity / 1GB),$slot.ConfiguredClockSpeed
            }
        } catch { Get-Text 'Some board or memory details are unavailable.' 'تعذرت قراءة بعض بيانات اللوحة أو الذاكرة.' }
    }
    ''
    Format-Heading (Get-Text 'Graphics and display' 'كرت الشاشة والعرض')
    $cards = @(Get-CimInstance -ClassName Win32_VideoController)
    if ($cards.Count -eq 0) { Get-Text 'No display information available.' 'لم تتوفر معلومات العرض.' }
    foreach ($card in $cards) {
        (Get-Text 'Graphics card (GPU)' 'كرت الشاشة') + '    ' + $card.Name
        '       ' + (Get-Text 'Driver version' 'إصدار التعريف') + '  ' + $card.DriverVersion
        $hz = $card.CurrentRefreshRate
        if ($hz -gt 1 -and $hz -lt 4294967295) {
            (Get-Text 'Resolution   {0} × {1}    /    Refresh rate   {2} Hz' 'الدقة   ‎{0} × {1}‎    /    تردد الشاشة   {2} هرتز') -f $card.CurrentHorizontalResolution,$card.CurrentVerticalResolution,$hz
        } else { Get-Text '       Check the refresh rate in Advanced display.' '       راجع معدل التحديث من العرض المتقدم.' }
    }
    ''
    Format-Heading (Get-Text 'Storage' 'التخزين')
    (Get-Text 'Free on {0}    {1:N1} GiB out of {2:N1} GiB' 'المساحة الفاضية على ‎{0}‎    {1:N1} من أصل {2:N1} جيجابايت') -f $disk.Name,($disk.AvailableFreeSpace/1GB),($disk.TotalSize/1GB)
    if ($Detailed) {
        try {
            $devices = @(Get-PhysicalDisk -ErrorAction Stop)
            foreach ($drive in $devices) {
                '{0}  /  {1:N0} GiB  /  {2}  /  {3}' -f $drive.Model,($drive.Size/1GB),$drive.MediaType,$drive.HealthStatus
            }
            if (!$devices.Count) { throw 'unavailable' }
        } catch { Get-Text 'Physical disk status unavailable.' 'حالة الأقراص الفعلية غير متاحة.' }
        Get-Text 'Disk status is a Windows indicator. Keep a separate backup.' 'حالة القرص مؤشر من ويندوز. احتفظ بنسخة احتياطية منفصلة.'
    } else {
        ''
        Get-Text 'Expected 144 or 240 Hz? Confirm the active monitor in Settings > System > Display > Advanced display.' 'تتوقع 144 أو 240 هرتز؟ راجع الشاشة النشطة من الإعدادات ثم النظام ثم العرض ثم العرض المتقدم.'
    }
}

function Write-PCReport {
    $dest = Pick-Folder (Get-Text 'Choose a folder for your report.' 'اختر مجلداً للتقرير.') $true
    if (!$dest) { return (Show-Cancelled) }
    $path = Join-Path $dest ((New-BackupName 'Report') + '.txt')
    $lines = @((Get-BrandName) + '    /    ' + (Get-Date -Format 'yyyy-MM-dd HH:mm'); ''; Get-PCInfo -Detailed)
    Write-NewText $path ($lines -join [Environment]::NewLine)
    Get-Text 'Report saved. Read it before you share it.' 'تم حفظ التقرير. راجعه قبل مشاركته.'
    $path
}

function Invoke-Cleanup {
    $prompt = Get-Text 'Open Windows Disk Cleanup? You can still cancel. Check each box before deleting files. Leave Recycle Bin unticked if you might need anything inside.' 'تبي تفتح أداة تنظيف القرص؟ تقدر تلغي قبل الحذف. راجع كل خيار عليه علامة صح. لا تحدد سلة المحذوفات إذا ممكن تحتاج شي منها.'
    if (!(Confirm-Task $prompt)) { return (Show-Cancelled) }
    $tool = Join-Path $system 'cleanmgr.exe'
    if (!(Test-Path -LiteralPath $tool)) {
        Start-Process 'ms-settings:storagerecommendations'
        return (Get-Text 'Disk Cleanup is unavailable. Review Storage recommendations in Settings.' 'أداة تنظيف القرص غير متاحة. راجع توصيات التنظيف في الإعدادات.')
    }
    $d = [IO.DriveInfo]::new($env:SystemDrive)
    $before = $d.AvailableFreeSpace
    Start-Process -FilePath $tool -ArgumentList ('/d ' + $env:SystemDrive) -Wait
    $after = $d.AvailableFreeSpace
    (Get-Text 'Free before' 'المتاح قبل التنظيف') + ('   {0:N2} GiB' -f ($before/1GB))
    (Get-Text 'Free after' 'المتاح بعد التنظيف') + ('    {0:N2} GiB' -f ($after/1GB))
    (Get-Text 'Net change' 'صافي التغير') + ('   {0:+0.0;-0.0;0.0} MiB' -f (($after-$before)/1MB))
    Get-Text 'Other activity can affect the numbers, even if you cancelled.' 'قد تتغير الأرقام بسبب نشاط تطبيقات أخرى حتى إذا ألغيت التنظيف.'
}

function Invoke-DriverManager {
    & (Join-Path $PSScriptRoot 'DriverManager.ps1') -Language $Language
}

function Invoke-Repair {
    $prompt = Get-Text 'Start repairing Windows system files? Save your work and finish updates first. Windows may download files and ask for administrator permission. It runs DISM first and then SFC if that succeeds. Keep the repair window open.' 'تبي تبدأ إصلاح ملفات ويندوز؟ احفظ شغلك وكمّل التحديثات أولاً. ويندوز بيطلب موافقة المسؤول وممكن يحمّل ملفات. تبدأ أداة DISM ثم تعمل أداة SFC إذا نجحت الخطوة الأولى. خلّ نافذة الإصلاح مفتوحة.'
    if (!(Confirm-Task $prompt)) { return (Show-Cancelled) }
    # Only the fixed Windows commands below run elevated. Never interpolate user input here.
    $argsLine = '/d /c .\Dism.exe /Online /Cleanup-Image /RestoreHealth '
    $argsLine += '|| (echo DISM did not return success. SFC skipped. & pause & exit /b 1) '
    $argsLine += '& .\sfc.exe /scannow & echo Read the Windows Resource Protection result above. & pause'
    $process = Start-Process -FilePath (Join-Path $system 'cmd.exe') -WorkingDirectory $system -Verb RunAs -ArgumentList $argsLine -PassThru -Wait
    if ($process.ExitCode -ne 0) {
        return (Get-Text 'Windows returned a nonzero status. Check the message in the repair window before retrying.' 'لم تكتمل العملية بشكل طبيعي. راجع رسالة نافذة الإصلاح قبل المحاولة مجدداً.')
    }
    Get-Text 'Use the final SFC message to judge the result. Restart if repairs were made. If Windows could not repair files, check the Microsoft guide in the README.' 'راجع رسالة SFC الأخيرة لمعرفة النتيجة. أعد التشغيل إذا تم إصلاح ملفات. إذا تعذر الإصلاح فراجع دليل مايكروسوفت المرفق في README.'
}


function Measure-Pings([int[]]$Samples) {
    # -1 is an unanswered ICMP probe. Count it separately from actual latencies.
    $received = @($Samples | Where-Object { $_ -ge 0 })
    $stats = $received | Measure-Object -Minimum -Maximum -Average
    $delta = @()
    for ($i=1; $i -lt $Samples.Count; $i++) {
        if ($Samples[$i] -ge 0 -and $Samples[$i-1] -ge 0) {
            $delta += [Math]::Abs($Samples[$i] - $Samples[$i-1])
        }
    }
    [pscustomobject]@{
        Count=$Samples.Count; Received=$received.Count; Lost=$Samples.Count-$received.Count
        Minimum=$stats.Minimum; Maximum=$stats.Maximum; Average=$stats.Average
        Variation=($delta | Measure-Object -Average).Average
    }
}

function Show-Pings([string]$Name,$Stats) {
    Format-Heading $Name
    (Get-Text 'Replies' 'عدد الردود') + ('  {0}/{1}    ' -f $Stats.Received,$Stats.Count) + (Get-Text 'Unanswered' 'بلا رد') + ('  {0:P0}' -f ($Stats.Lost/$Stats.Count))
    if (!$Stats.Received) {
        Get-Text 'No reply. Some networks block this test even when websites work.' 'ما وصل أي رد. بعض الشبكات تمنع هذا الفحص حتى لو المواقع تفتح عندك.'
        return
    }
    (Get-Text 'Average delay   {0:N1} ms   (lowest {1}, highest {2})' 'متوسط التأخير   {0:N1} ملّي ثانية   (الأقل {1} والأعلى {2})') -f $Stats.Average,$Stats.Minimum,$Stats.Maximum
    if ($null -ne $Stats.Variation) {
        (Get-Text 'Average change between consecutive replies' 'متوسط الفرق بين الردود المتتالية') + ('   {0:N1} ms' -f $Stats.Variation)
    }
}

function Get-LocalGateway {
    $gateway = $null
    try {
        $route = Get-NetRoute -DestinationPrefix '0.0.0.0/0' -AddressFamily IPv4 -ErrorAction Stop |
          Where-Object { $_.NextHop -ne '0.0.0.0' } |
          Sort-Object -Property { [long]$_.RouteMetric + [long]$_.InterfaceMetric } |
          Select-Object -First 1
        $gateway = $route.NextHop
    } catch { $gateway = $null }
    return $gateway
}

function Invoke-PingDoctor {
    $gateway=Get-LocalGateway
    $localTimes = @()
    $publicTimes = @()
    $sender = [Net.NetworkInformation.Ping]::new()
    try {
        for ($i=0; $i -lt 10; $i++) {
            if ($gateway) {
                try {
                    $reply = $sender.Send([Net.IPAddress]::Parse($gateway),900)
                    if ($reply.Status -eq 'Success') { $localTimes += [int]$reply.RoundtripTime } else { $localTimes += -1 }
                } catch { $localTimes += -1 }
            }
            try {
                $reply = $sender.Send([Net.IPAddress]::Parse('1.1.1.1'),1200)
                if ($reply.Status -eq 'Success') { $publicTimes += [int]$reply.RoundtripTime } else { $publicTimes += -1 }
            } catch { $publicTimes += -1 }
            Start-Sleep -Milliseconds 250
        }
    } finally { $sender.Dispose() }
    $localStats = $null
    if ($gateway) {
        $localStats = Measure-Pings $localTimes
        Show-Pings (Get-Text 'Your router' 'الراوتر عندك') $localStats
    } else { Get-Text 'Could not find the router to run the local test.' 'ما قدرنا نحدد الراوتر لفحص الشبكة الداخلية.' }
    ''
    $externalStats = Measure-Pings $publicTimes
    Show-Pings (Get-Text 'Internet   /   Cloudflare 1.1.1.1' 'الإنترنت   /   كلاودفلير 1.1.1.1') $externalStats
    ''
    Format-Heading (Get-Text 'Steam store address (DNS)' 'البحث عن عنوان متجر ستيم')
    try {
        $watch = [Diagnostics.Stopwatch]::StartNew()
        $dnsResult = @(Resolve-DnsName -Name store.steampowered.com -Type A -DnsOnly -QuickTimeout -ErrorAction Stop | Where-Object { $_.IPAddress })
        $watch.Stop()
        if (!$dnsResult.Count) { throw 'No address' }
        (Get-Text 'Resolved, possibly from cache' 'نجح البحث وقد تكون النتيجة مخزنة مؤقتاً') + ('   {0} ms' -f $watch.ElapsedMilliseconds)
    } catch { Get-Text 'No successful lookup. Check DNS and your internet connection.' 'ما قدرنا نلقى عنوان المتجر. تأكد من اتصال الإنترنت وجرّب مرة ثانية.' }
    ''
    if ($localStats -and $localStats.Received -and ($localStats.Lost -or $localStats.Maximum -gt 25)) {
        Get-Text 'Check the local link first. Try Ethernet and repeat while downloads are paused.' 'تحقق من الشبكة المحلية أولاً. جرّب الكابل وأعد الفحص بعد إيقاف التنزيلات.'
    } elseif ($localStats -and $localStats.Received -eq 10 -and $externalStats.Lost) {
        Get-Text 'Only the external test missed replies. Repeat later and compare with the game network graph.' 'غابت ردود في الاختبار الخارجي فقط. أعد الفحص لاحقاً وقارن بإحصاءات اللعبة.'
    } else {
        Get-Text 'If only one game lags, check its server region and in-game network graph. Repeat this test during the lag.' 'إذا كان التأخير في لعبة واحدة، راجع منطقة الخادم وإحصاءات الشبكة داخل اللعبة وأعد الفحص وقت التأخير.'
    }
    Get-Text 'This short ICMP sample cannot measure your game server or prove the cause of lag.' 'الأرقام تخص هذا الاختبار. بنق اللعبة قد يختلف حسب موقع السيرفر.'
}

function Read-EventGroup([string]$Log,[string]$Provider,[int]$Number) {
    $query = @{LogName=$Log;ProviderName=$Provider;Id=$Number;StartTime=(Get-Date).AddDays(-7)}
    try { Get-WinEvent -FilterHashtable $query -MaxEvents 25 -ErrorAction Stop }
    catch {
        if ($_.FullyQualifiedErrorId -notlike 'NoMatchingEventsFound*') { throw }
    }
}

function Show-Crashes {
    $groups = @(
        @{Log='Application';Provider='Application Error';Number=1000;Label=(Get-Text 'App crash' 'تعطل تطبيق')},
        @{Log='Application';Provider='Application Hang';Number=1002;Label=(Get-Text 'App stopped responding' 'توقف تطبيق عن الاستجابة')},
        @{Log='System';Provider='Microsoft-Windows-Kernel-Power';Number=41;Label=(Get-Text 'Unexpected restart' 'إعادة تشغيل غير متوقعة')},
        @{Log='System';Provider='Microsoft-Windows-WER-SystemErrorReporting';Number=1001;Label=(Get-Text 'Windows stop error' 'خطأ توقف ويندوز')},
        @{Log='System';Provider='Display';Number=4101;Label=(Get-Text 'Display driver reset' 'إعادة تشغيل تعريف العرض')}
    )
    $all = @()
    $missing = @()
    foreach ($group in $groups) {
        try {
            $events = @(Read-EventGroup $group.Log $group.Provider $group.Number)
            foreach ($record in $events) {
                $app = ''
                if ($group.Log -eq 'Application' -and $record.Properties.Count -gt 0) {
                    $app = [IO.Path]::GetFileName([string]$record.Properties[0].Value)
                    if ($app -notmatch '^[^\\/:*?"<>|\r\n]{1,100}\.exe$') { $app = '' }
                }
                $all += [pscustomobject]@{ Time=$record.TimeCreated; Number=$group.Number; Label=$group.Label; App=$app }
            }
        } catch { $missing += $group.Provider }
    }
    Format-Heading (Get-Text 'Past 7 days  /  up to 25 events per type' 'آخر 7 أيام  /  حتى 25 حدثاً لكل نوع')
    if ($missing.Count) { (Get-Text 'Logs unavailable' 'سجلات غير متاحة') + '   ' + ($missing -join ', ') }
    if (!$all.Count) { return (Get-Text 'No matching crashes in the logs Windows could read.' 'ما لقينا أعطال مطابقة في السجلات اللي قدرنا نقرأها.') }
    foreach ($ev in ($all | Sort-Object Time -Descending | Select-Object -First 20)) {
        '{0:dd MMM HH:mm}   #{1}   {2}   {3}' -f $ev.Time,$ev.Number,$ev.Label,$ev.App
    }
    ''
    $frequent = @($all | Where-Object { $_.App } | Group-Object App | Sort-Object Count -Descending)
    foreach ($hit in ($frequent | Select-Object -First 5)) { '{0}   x{1}' -f $hit.Name,$hit.Count }
    if ($all.Number -contains 1000 -or $all.Number -contains 1002) {
        Get-Text 'App failure  /  If one game repeats, verify its installed files and test it with overlays closed.' 'إذا تكرر اسم لعبة، افحص ملفاتها من المشغّل وجرّب تقفل الإضافات اللي تعرض معلومات فوق اللعبة.'
    }
    if ($all.Number -contains 41) {
        Get-Text 'Event 41 records an unclean restart. Check nearby events and temperatures before blaming the power supply.' 'رمز 41 يعني أن الجهاز أعاد التشغيل فجأة. راجع الحرارة والأعطال بنفس الوقت. الرمز وحده ما يثبت أن المشكلة من مزوّد الطاقة.'
    }
    if ($all.Number -contains 1001) {
        Get-Text 'Windows stop error  /  Record the stop code in Event Viewer and note recent hardware or driver changes.' 'خطأ توقف  /  دوّن رمز التوقف من عارض الأحداث وراجع تغييرات العتاد والتعريفات الأخيرة.'
    }
    if ($all.Number -contains 4101) {
        Get-Text 'Display reset  /  Check the GPU driver history and whether the issue began after an update.' 'توقف العرض  /  راجع تاريخ تحديث تعريف كرت الشاشة وتوقيت بداية المشكلة.'
    }
}

function Show-Startup {
    $entries = @(Get-CimInstance Win32_StartupCommand | Select-Object -ExpandProperty Name | Sort-Object -Unique)
    $optional = '^(Steam|Discord|EpicGamesLauncher|Battle\.net|Spotify|GOG Galaxy|RiotClient|Ubisoft Connect|EA Desktop)(\b|$)'
    Format-Heading (Get-Text 'Launchers and chat apps to review' 'مشغلات وتطبيقات محادثة للمراجعة')
    $review = @($entries | Where-Object { $_ -match $optional })
    if ($review.Count) { $review } else { Get-Text 'No familiar launcher names found.' 'لا توجد أسماء مشغلات معروفة.' }
    ''
    Format-Heading (Get-Text 'Other registered startup entries' 'عناصر بدء التشغيل الأخرى')
    $entries | Where-Object { $_ -notmatch $optional }
    ''
    Get-Text 'Names alone cannot establish safety or enabled status. Check impact in Task Manager > Startup apps. Windows Settings has the switches.' 'الاسم وحده لا يحدد سلامة البرنامج أو حالة تشغيله. راجع التأثير في إدارة المهام ثم تطبيقات بدء التشغيل وعدّل الخيارات من الإعدادات.'
    if (Confirm-Task (Get-Text 'Open Settings to review startup switches? The app leaves them as they are.' 'هل تفتح إعدادات بدء التشغيل للمراجعة؟ لن يغيّر البرنامج أي خيار.')) {
        Start-Process 'ms-settings:startupapps'
    }
}


function Get-AppList {
    [pscustomobject]@{ Name='Steam';      Id='Valve.Steam' }
    [pscustomobject]@{ Name='Discord';    Id='Discord.Discord' }
    [pscustomobject]@{ Name='OBS Studio'; Id='OBSProject.OBSStudio' }
    [pscustomobject]@{ Name='7-Zip';      Id='7zip.7zip' }
    [pscustomobject]@{ Name=(Get-Text 'NVIDIA App  /  official download page' 'NVIDIA App  /  صفحة التحميل الرسمية'); Id='NVIDIA' }
}

function Select-Apps {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    $apps = @(Get-AppList)
    $f = New-Object Windows.Forms.Form
    try {
        $f.Text = (Get-BrandName) + (Get-Text '   /   Apps' '   /   البرامج')
        $f.StartPosition = 'CenterScreen'
        $f.TopMost = $true
        $f.AutoScaleMode = 'Dpi'
        $f.Font = [Drawing.Font]::new('Segoe UI',11)
        $f.ClientSize = [Drawing.Size]::new(470,320)
        $f.FormBorderStyle = 'FixedDialog'
        $f.MaximizeBox = $false
        if ($Language -eq 'ar') { $f.RightToLeft = 'Yes'; $f.RightToLeftLayout = $true }
        $list = New-Object Windows.Forms.CheckedListBox
        $list.SetBounds(20,20,430,218)
        $list.CheckOnClick = $true
        foreach ($app in $apps) { [void]$list.Items.Add($app.Name,$false) }
        $yes = New-Object Windows.Forms.Button
        $yes.SetBounds(260,253,190,42)
        $yes.Text = Get-Text 'Review selection' 'راجع اختياراتك'
        $yes.DialogResult = 'OK'
        $no = New-Object Windows.Forms.Button
        $no.SetBounds(20,253,150,42)
        $no.Text = Get-Text 'Cancel' 'إلغاء'
        $no.DialogResult = 'Cancel'
        $f.Controls.AddRange([Windows.Forms.Control[]]@($list,$yes,$no))
        $f.CancelButton = $no
        if ($f.ShowDialog() -eq 'OK') {
            foreach ($ix in $list.CheckedIndices) { $apps[$ix] }
        }
    } finally { $f.Dispose() }
}

function Install-GameApps {
    $picked = @(Select-Apps)
    if (!$picked.Count) { return (Show-Cancelled) }
    $prompt = Get-Text 'Continue with the choices below? Selected apps will install. NVIDIA opens a download page only. Review the installer and agreement prompts.' 'تبي تكمّل بالخيارات أدناه؟ سيتم تثبيت البرامج اللي اخترتها. خيار NVIDIA يفتح صفحة التحميل فقط. راجع شروط التثبيت قبل الموافقة.' 
    if (!(Confirm-Task ($prompt + [Environment]::NewLine + ($picked.Name -join ', ')))) { return (Show-Cancelled) }
    $winget = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Microsoft\WindowsApps\winget.exe'
    foreach ($app in $picked) {
        if ($app.Id -eq 'NVIDIA') {
            Start-Process 'https://www.nvidia.com/en-us/software/nvidia-app/'
            Get-Text 'NVIDIA  /  Complete the download and installation on the official site.' 'NVIDIA  /  أكمل التنزيل والتثبيت من الموقع الرسمي.'
            continue
        }
        if (!(Test-Path -LiteralPath $winget)) {
            $app.Name + '   /   ' + (Get-Text 'WinGet missing. Install or update App Installer in Microsoft Store.' 'لا يتوفر WinGet. ثبّت أو حدّث App Installer من متجر مايكروسوفت.')
            continue
        }
        try {
            $argv = @('install','--id',$app.Id,'--exact','--source','winget','--no-upgrade')
            $run = Start-Process -FilePath $winget -ArgumentList $argv -PassThru -Wait
            if ($run.ExitCode -eq 0) { $app.Name + '   /   ' + (Get-Text 'WinGet completed.' 'اكتملت عملية WinGet.') }
            else { $app.Name + '   /   ' + (Get-Text 'No confirmed installation. Check if already installed. Exit code' 'لم يتم تأكيد التثبيت. تحقق مما إذا كان البرنامج مثبتاً. رمز الخروج') + '   ' + $run.ExitCode }
        } catch { $app.Name + '   /   ' + $_.Exception.Message }
    }
}

# No task name, file name or text from Windows is evaluated as code.
. (Join-Path $PSScriptRoot 'Checks.ps1')
. (Join-Path $PSScriptRoot 'Snapshots.ps1')
. (Join-Path $PSScriptRoot 'Live.ps1')
switch -Exact ($Task) {
    { $_ -in @('health','ready') } {
        $cards=@(Get-CheckCards (Get-Readings $Task) -Gaming:($Task -eq 'ready'))
        if ($AsUI) { [pscustomobject]@{Kind='Dashboard'; Cards=$cards} }
        else { Format-CheckCards $cards }
    }
    'share'        { New-SupportText (Get-Readings 'share') }
    'live'         { Show-LiveWindow }
    'changes'      { Invoke-Changes }
    'check'        { Get-PCInfo }
    'clean'        { Invoke-Cleanup }
    'gaming'       { & (Join-Path $PSScriptRoot 'GamingWindow.ps1') -Language $Language }
    'drivers'      { Invoke-DriverManager }
    'repair'       { Invoke-Repair }
    'apps'         { Install-GameApps }
    'ping'         { Invoke-PingDoctor }
    'crashes'      { Show-Crashes }
    'driverbackup' { Export-Drivers }
    'storage'      { Show-Storage }
    'startup'      { Show-Startup }
    'report'       { Write-PCReport }
    'saves'        { Invoke-SaveGuard }
    'functions'    { } # Shared helpers for UI and offline tests
    default        { throw (Get-Text 'Unknown task. Choose a tool from the menu.' 'اختر أداة من القائمة.') }
}
