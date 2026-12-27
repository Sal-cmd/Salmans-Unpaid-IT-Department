#requires -Version 5.1
[CmdletBinding()]
param(
    [ValidateSet('en','ar')][string]$Language='en',
    [string]$Review='',
    [switch]$TestUI
)
$ErrorActionPreference='Stop'
$engineFile=Join-Path $PSScriptRoot 'DriverEngine.ps1'
$managerFile=$PSCommandPath
. $engineFile
$adminReview=![string]::IsNullOrWhiteSpace($Review)
if ($adminReview -and (!(Test-DriverKeys ($Review -split ',')) -or !(Test-DriverAdmin))) {
    throw (Get-DText 'Invalid review request or missing administrator permission.' 'طلب مراجعة غير صالح أو صلاحية المسؤول غير متوفرة.')
}
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
[xml]$layout=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'DriverWindow.xaml') -Encoding UTF8 -Raw
$reader=[Xml.XmlNodeReader]::new($layout)
try { $dialog=[Windows.Markup.XamlReader]::Load($reader) } finally { $reader.Dispose() }
$area=[Windows.SystemParameters]::WorkArea
$dialog.Width=[Math]::Min($dialog.Width,$area.Width)
$dialog.Height=[Math]::Min($dialog.Height,$area.Height)
$dialog.FlowDirection=Get-DText 'LeftToRight' 'RightToLeft'
$controls=@{}
foreach ($widget in $layout.SelectNodes('//*[@Name]')) {
    $key=$widget.GetAttribute('Name')
    if ($key -eq 'Frame') { continue }
    $controls[$key]=$dialog.FindName($key)
    if (!$controls[$key]) { throw ('Driver manager control missing  ' + $key) }
}
$panel=@{
    Tab='Updates'; Data=$null; Ready=@(); Issues=@(); Picks=@(); Job=$null; Session=$null
    Pipe=$null; Mode=''; Tracker=$null; Child=$null; Folder=''; Exit=10; Summary=''
}
$poll=[Windows.Threading.DispatcherTimer]::new()
$poll.Interval=[timespan]::FromMilliseconds(250)
$filterTimer=[Windows.Threading.DispatcherTimer]::new()
$filterTimer.Interval=[timespan]::FromMilliseconds(220)
$controls.Heading.Text=Get-DText 'Driver manager' 'إدارة التعريفات'
$dialog.Title='Mint · v1.0 · ' + $controls.Heading.Text
$controls.TopLine.Text=Get-DText 'Apps & backups' 'البرامج والنسخ الاحتياطي'
$controls.Intro.Text=Get-DText 'Scan your PC for missing drivers and Windows Update offers. You choose what to install after the scan.' 'نفحص جهازك للتعريفات الناقصة والتحديثات المتوفرة في ويندوز. بعد الفحص أنت تختار وش تثبّت.'
$controls.CloseDriver.Content=Get-DText 'Close' 'إغلاق'
$controls.Refresh.Content=Get-DText 'Scan again' 'إعادة الفحص'
$controls.SearchLabel.Text=Get-DText 'Search devices or versions' 'ابحث عن جهاز أو إصدار'
$controls.Search.ToolTip=Get-DText 'Try audio, Bluetooth or a version number.' 'جرّب صوت أو بلوتوث أو رقم إصدار.'
[Windows.Automation.AutomationProperties]::SetName($controls.Search,$controls.SearchLabel.Text)
$controls.Optional.Content=Get-DText 'Windows optional updates' 'تحديثات ويندوز الاختيارية'
$controls.BackupFolder.Content=Get-DText 'Open backup' 'فتح النسخة الاحتياطية'
$controls.Primary.Content=Get-DText 'Update All' 'تحديث الكل'
$controls.Primary.IsEnabled=$false
$controls.Tabs.Visibility='Collapsed'
if ($adminReview) {
    $controls.TopLine.Text=$controls.Heading.Text
    $controls.Heading.Text=Get-DText 'Review your drivers' 'راجع التعريفات'
    $dialog.Title='Mint · v1.0 · ' + $controls.Heading.Text
    $controls.CloseDriver.Content=Get-DText 'Cancel' 'إلغاء'
    $controls.Optional.Visibility='Collapsed'
    $controls.Primary.Content=Get-DText 'Back up & install' 'نسخ احتياطي وتثبيت'
    $controls.Intro.Text=Get-DText 'Untick anything you want to skip. Save your work and plug in your laptop. We will export third-party driver packages to ProgramData first. Allow several GB of free space. Windows may need a restart.' 'شِل علامة الصح عن أي تعريف ما تبي تثبّته. احفظ شغلك ووصل اللابتوب بالشاحن. بننسخ حزم التعريفات الخارجية أولاً في ProgramData. تأكد من وجود عدة جيجابايت فاضية. قد تحتاج إعادة تشغيل.'
}

function New-DriverLabel([string]$Text,[string]$Color,[int]$Size,[string]$Weight) {
    $label=[Windows.Controls.TextBlock]::new()
    $label.Text=$Text
    $label.TextWrapping='Wrap'
    $label.Foreground=$Color
    $label.FontSize=$Size
    $label.FontWeight=$Weight
    $label.Margin='0,2'
    return $label
}

function Add-DriverRow($Item,[switch]$Pick) {
    $border=[Windows.Controls.Border]::new()
    $border.BorderThickness='0,0,0,1'
    $border.BorderBrush='#2F3944'
    $border.Padding='3,9,3,10'
    $box=[Windows.Controls.StackPanel]::new()
    [void]$box.Children.Add((New-DriverLabel $Item.Title '#F3F8FC' 15 'SemiBold'))
    if ($Item.Detail) { [void]$box.Children.Add((New-DriverLabel $Item.Detail '#C1CEDB' 14 'Normal')) }
    if ($Item.Note -and !$Pick) { [void]$box.Children.Add((New-DriverLabel $Item.Note '#63E5C2' 14 'SemiBold')) }
    if ($Pick) {
        $pickBox=[Windows.Controls.CheckBox]::new()
        $pickBox.Content=$box
        $pickBox.IsChecked=$true
        $pickBox.Padding='9,0,0,0'
        $pickBox.HorizontalContentAlignment='Stretch'
        $pickBox.Tag=$Item.Key
        [Windows.Automation.AutomationProperties]::SetName($pickBox,$Item.Title)
        $pickBox.Add_Click({ Update-DriverCount })
        $panel.Picks+=@($pickBox)
        $border.Child=$pickBox
    } else { $border.Child=$box }
    [void]$controls.Rows.Children.Add($border)
}

function Set-ListMessage([string]$Text) {
    $controls.Rows.Children.Clear()
    $notice=New-DriverLabel $Text '#C1CEDB' 15 'Normal'
    $notice.Margin='7,18'
    [void]$controls.Rows.Children.Add($notice)
}

function Update-DriverCount {
    $n=@($panel.Picks | Where-Object { $_.IsChecked }).Count
    $controls.Status.Text=(Get-DText '{0} selected. If the backup check fails, nothing will install.' 'اخترت {0}. إذا فشل التحقق من النسخة الاحتياطية ما راح نثبّت أي تعريف.') -f $n
    $controls.Primary.IsEnabled=($n -gt 0)
}

function Show-DriverTab([string]$Tab) {
    $filterTimer.Stop()
    $panel.Tab=$Tab
    foreach ($name in 'Updates','Problems','Devices') {
        $controls[$name].Foreground=if ($name -eq $Tab) { '#0C1724' } else { '#F3F8FC' }
        $controls[$name].Background=if ($name -eq $Tab) { '#63E5C2' } else { '#1A2A39' }
    }
    $controls.Rows.Children.Clear()
    $controls.Scroll.ScrollToHome()
    $controls.SearchBar.Visibility=if ($Tab -eq 'Devices') { 'Visible' } else { 'Collapsed' }
    $controls.Primary.Visibility=if ($Tab -eq 'Updates' -and $panel.Ready.Count) { 'Visible' } else { 'Collapsed' }
    $controls.Primary.IsEnabled=($Tab -eq 'Updates' -and $panel.Ready.Count -gt 0)
    $data=$panel.Data
    if ($Tab -eq 'Devices') {
        $q=$controls.Search.Text.Trim()
        $rows=@($data.Devices | Where-Object {
            !$q -or (($_.Title,$_.Detail,$_.Note,$_.Tags -join ' ').IndexOf($q,[StringComparison]::OrdinalIgnoreCase) -ge 0)
        })
        $empty=Get-DText 'No matches. Try a shorter search.' 'ما فيه نتائج مطابقة. جرّب كلمة أقصر.'
        $controls.Status.Text=Get-DText 'Look for code 28 under Needs attention to identify missing drivers. Some devices have no version to display.' 'إذا ما ظهر رقم الإصدار، راجع «تحتاج انتباهك». رمز 28 يعني أن التعريف ناقص.'
    } elseif ($Tab -eq 'Problems') {
        $rows=$panel.Issues
        $empty=Get-DText 'Windows reported no device problems.' 'ويندوز ما أبلغ عن مشاكل في الأجهزة.'
        $controls.Status.Text=Get-DText 'Code 28 means a missing driver. If there is no matching offer, check your support page for your PC or device.' 'رمز 28 يعني أن التعريف ناقص. إذا ما حصلت تحديث مناسب، راجع صفحة الدعم لشركة جهازك.'
    } else {
        $rows=$data.Offers
        $empty=Get-DText 'Windows Update offered no drivers. Your device maker may have other versions.' 'ما فيه تعريفات متاحة عبر تحديثات ويندوز. ممكن تحصل إصدارات أخرى عند الشركة المصنّعة.'
        $controls.Status.Text=Get-DText 'Update All opens a review after administrator approval. Manual items stay out. Optional updates can be older.' '«تحديث الكل» يفتح شاشة المراجعة بعد موافقة المسؤول. التعريفات اليدوية مستثناة. بعض التحديثات الاختيارية قد تكون أقدم.'
        if ($data.ErrorText) { $empty=$data.ErrorText; $controls.Status.Text=Get-DText 'Check your connection and scan again.' 'تأكد من الاتصال وأعد الفحص.' }
    }
    if (!$data.Devices.Count -and $data.ErrorText) { $empty=$data.ErrorText }
    if (!$rows.Count) { Set-ListMessage $empty }
    else { foreach ($row in $rows) { Add-DriverRow $row } }
}

function Show-DriverScan($Data) {
    $panel.Data=$Data
    $panel.Ready=@()
    if (!$Data.ErrorText -and $Data.Devices.Count) { $panel.Ready=@($Data.Offers | Where-Object { $_.Eligible }) }
    $panel.Issues=@($Data.Devices | Where-Object { $_.Problem })
    $missing=@($panel.Issues | Where-Object { $_.Missing }).Count
    if ($adminReview) {
        if ($Data.ErrorText) { throw $Data.ErrorText }
        $choices=@(Select-ReviewedDrivers $Data.Offers ($Review -split ','))
        $panel.Picks=@()
        $controls.Rows.Children.Clear()
        foreach ($choice in $choices) { Add-DriverRow $choice -Pick }
        Update-DriverCount
        return
    }
    $controls.Tabs.Visibility='Visible'
    $u=if ($Data.ErrorText) { '–' } else { $Data.Offers.Count }
    $controls.Updates.Content=(Get-DText 'Updates' 'التحديثات') + '   ' + $u
    $controls.Problems.Content=(Get-DText 'Needs attention' 'تحتاج انتباهك') + '   ' + $panel.Issues.Count
    $controls.Devices.Content=(Get-DText 'My devices' 'أجهزتي') + '   ' + $Data.Devices.Count
    $controls.Primary.Content=(Get-DText 'Update All' 'تحديث الكل') + '   (' + $panel.Ready.Count + ')'
    $controls.Intro.Text=if (!$Data.Devices.Count) { Get-DText 'Device scan unavailable. Try again.' 'تعذّر فحص الأجهزة. حاول مرة ثانية.' }
        elseif ($Data.ErrorText) { (Get-DText '{0} devices checked. {1} missing drivers. Update search incomplete.' 'فحصنا {0} جهاز. عدد التعريفات الناقصة {1}. البحث عن تحديثات غير مكتمل.') -f $Data.Devices.Count,$missing }
        else { (Get-DText '{0} devices checked. {1} missing drivers. {2} updates ready for review.' 'فحصنا {0} جهاز. عدد التعريفات الناقصة {1}. التحديثات الجاهزة للمراجعة {2}.') -f $Data.Devices.Count,$missing,$panel.Ready.Count }
    $panel.Summary=$controls.Intro.Text
    Show-DriverTab 'Updates'
    if ($Data.Devices.Count -and !$Data.ErrorText -and !$Data.Offers.Count -and $missing) { Show-DriverTab 'Problems' }
}

function Set-DriverBusy([bool]$Busy) {
    $controls.Progress.IsIndeterminate=$Busy
    $controls.CloseDriver.IsEnabled=!$Busy
    $controls.Optional.IsEnabled=!$Busy
    $controls.Tabs.IsEnabled=!$Busy
    $controls.Search.IsEnabled=!$Busy
    $controls.Rows.IsEnabled=!$Busy
    $controls.Primary.IsEnabled=$false
}

function Close-DriverWorker {
    $poll.Stop()
    $panel.Job=$null
    if ($panel.Pipe) { $panel.Pipe.Dispose(); $panel.Pipe=$null }
    if ($panel.Session) { $panel.Session.Dispose(); $panel.Session=$null }
    Set-DriverBusy $false
}

function Show-BackupPath([string]$Folder) {
    if (!$Folder) { return }
    $panel.Folder=$Folder
    $controls.Location.Text=$Folder
    $controls.Location.Visibility='Visible'
    $controls.BackupFolder.Visibility='Visible'
}

function Show-DriverFailure([string]$Details) {
    $controls.Primary.Visibility='Collapsed'
    $controls.CloseDriver.Content=Get-DText 'Close' 'إغلاق'
    $panel.Exit=12
    if (!$adminReview) {
        $panel.Summary=$Details
        Show-DriverScan ([pscustomobject]@{Offers=@();Devices=@();ErrorText=$Details})
        return
    }
    Show-BackupPath $panel.Tracker.Folder
    $controls.Heading.Text=Get-DText 'Update stopped' 'توقف التحديث'
    $controls.Intro.Text=if ($panel.Tracker.InstallStarted) {
        Get-DText 'Installation could not be confirmed. Check Windows Update history before retrying.' 'تعذّر تأكيد التثبيت. راجع سجل تحديثات ويندوز قبل إعادة المحاولة.'
    } else { Get-DText 'No driver installation started.' 'لم يبدأ تثبيت أي تعريف.' }
    Set-ListMessage $Details
    $controls.Status.Text=Get-DText 'Close this window and scan again when ready.' 'أغلق النافذة وأعد الفحص لما تكون جاهز.'
}

function Show-DriverResult($Result) {
    $controls.Heading.Text=Get-DText 'Update results' 'نتائج التحديث'
    $controls.Intro.Text=$Result.Message
    $controls.Primary.Visibility='Collapsed'
    $controls.CloseDriver.Content=Get-DText 'Close' 'إغلاق'
    $controls.Rows.Children.Clear()
    foreach ($row in $Result.Rows) { Add-DriverRow $row }
    $controls.Scroll.ScrollToHome()
    Show-BackupPath $Result.Folder
    $controls.Status.Text=Get-DText 'Third-party driver backup saved here. Keep this folder.' 'حفظنا نسخة التعريفات هنا. احتفظ بالمجلد.'
    $panel.Exit=if ($Result.Reboot) { 11 } elseif ($Result.Complete) { 0 } else { 12 }
}

function Start-DriverWorker([string]$Mode,[string[]]$Keys=@()) {
    if ($panel.Job -or $panel.Child -or $TestUI) { return }
    if ($Mode -eq 'Install' -and (!$adminReview -or !(Test-DriverKeys $Keys))) { return }
    $filterTimer.Stop()
    $panel.Mode=$Mode
    $panel.Tracker=[hashtable]::Synchronized(@{Status=(Get-DText 'Starting…' 'جارٍ البدء…'); Folder=''; InstallStarted=$false})
    Set-DriverBusy $true
    $controls.Status.Text=$panel.Tracker.Status
    $controls.Rows.Children.Clear()
    if ($Mode -eq 'Scan') {
        $controls.Tabs.Visibility='Collapsed'
        $controls.SearchBar.Visibility='Collapsed'
        $controls.Primary.Visibility=if ($adminReview) { 'Visible' } else { 'Collapsed' }
        Set-ListMessage (Get-DText 'Searching for drivers. Nothing will install during this scan.' 'جارٍ فحص التعريفات. ما راح نثبّت أي شي أثناء الفحص.')
    } else {
        $controls.Heading.Text=Get-DText 'Updating drivers' 'تحديث التعريفات'
        $controls.Intro.Text=Get-DText 'Leave the computer on. You will see a result for each driver. This tool never restarts your PC automatically.' 'خلّ جهازك شغّال. بتشوف نتيجة كل تعريف. البرنامج ما يعيد تشغيل الجهاز تلقائياً.'
        $controls.Primary.Visibility='Collapsed'
        Set-ListMessage (Get-DText '1   Check selection     /     2   Back up     /     3   Download     /     4   Install' '١   التحقق     /     ٢   النسخ الاحتياطي     /     ٣   التحميل     /     ٤   التثبيت')
    }
    try {
        $panel.Session=[Management.Automation.Runspaces.RunspaceFactory]::CreateRunspace()
        $panel.Session.ApartmentState='STA'
        $panel.Session.ThreadOptions='ReuseThread'
        $panel.Session.Open()
        $panel.Pipe=[Management.Automation.PowerShell]::Create()
        $panel.Pipe.Runspace=$panel.Session
        # Static script. All dynamic values, including IDs, are passed as typed data.
        $jobCode={
            param($Engine,$Language,$Mode,[string[]]$Keys,[hashtable]$Tracker)
            $ProgressPreference='SilentlyContinue'
            $ErrorActionPreference='Stop'
            . $Engine
            if ($Mode -eq 'Scan') { Get-DriverScan $Tracker }
            elseif ($Mode -eq 'Install') { Invoke-DriverBatch $Keys $Tracker }
        }
        [void]$panel.Pipe.AddScript($jobCode.ToString()).AddArgument($engineFile).AddArgument($Language).AddArgument($Mode).AddArgument($Keys).AddArgument($panel.Tracker)
        $panel.Job=$panel.Pipe.BeginInvoke()
        $poll.Start()
    } catch {
        Close-DriverWorker
        Show-DriverFailure $_.Exception.GetBaseException().Message
    }
}

function Start-DriverReview {
    if ($TestUI -or $adminReview -or $panel.Job -or $panel.Child -or !$panel.Ready.Count) { return }
    $keys=@($panel.Ready | ForEach-Object { $_.Key })
    if (!(Test-DriverKeys $keys)) { $controls.Status.Text=Get-DText 'Invalid selection. Scan again.' 'الاختيار غير صالح. أعد الفحص.'; return }
    $systemDir=[Environment]::SystemDirectory
    $exe=Join-Path $systemDir 'WindowsPowerShell\v1.0\powershell.exe'
    $policy=''
    if ((Get-ExecutionPolicy -Scope Process) -eq 'RemoteSigned' -and !@(Get-ExecutionPolicy -List | Where-Object { $_.Scope -ne 'Process' -and $_.ExecutionPolicy -ne 'Undefined' }).Count) {
        $policy=' -ExecutionPolicy RemoteSigned'
    }
    # No file paths, driver names, or raw commands from the scan cross the elevation boundary.
    $arguments='-NoLogo -NoProfile -STA' + $policy + ' -File "' + $managerFile + '" -Language ' + $Language + ' -Review "' + ($keys -join ',') + '"'
    try {
        $panel.Child=Start-Process -FilePath $exe -WorkingDirectory $systemDir -ArgumentList $arguments -Verb RunAs -PassThru -ErrorAction Stop
        Set-DriverBusy $true
        $controls.Status.Text=Get-DText 'Check the review window. You can cancel before installation.' 'راجع نافذة التأكيد. تقدر تلغي قبل التثبيت.'
        $poll.Start()
    } catch {
        $controls.Status.Text=Get-DText 'Administrator approval was cancelled or unavailable. No drivers were changed.' 'تم إلغاء موافقة المسؤول أو تعذّرت. ما تغيّر أي تعريف.'
    }
}

$poll.Add_Tick({
    if ($panel.Child) {
        if (!$panel.Child.HasExited) { return }
        $poll.Stop()
        $resultCode=$panel.Child.ExitCode
        $panel.Child.Dispose()
        $panel.Child=$null
        Set-DriverBusy $false
        [void]$dialog.Activate()
        if ($resultCode -eq 10) {
            $controls.Status.Text=Get-DText 'Cancelled before installation.' 'تم الإلغاء قبل التثبيت.'
            $controls.Primary.IsEnabled=($panel.Ready.Count -gt 0)
            return
        }
        $panel.Summary=switch ($resultCode) {
            0 { Get-DText 'Installation completed. Scan again to check current versions.' 'اكتمل التثبيت. أعد الفحص لمراجعة الإصدارات الحالية.' }
            11 { Get-DText 'Restart Windows, then scan again. Check update history for individual results.' 'أعد تشغيل ويندوز ثم أعد الفحص. راجع السجل لمعرفة نتيجة كل تحديث.' }
            12 { Get-DText 'Some updates could not be confirmed. Check update history and scan again.' 'تعذّر تأكيد بعض التحديثات. راجع السجل وأعد الفحص.' }
            default { Get-DText 'Unable to confirm the update. Check administrator permission, script policy and Windows Update history.' 'تعذّر تأكيد التحديث. تحقق من صلاحيات المسؤول وسياسة التشغيل وسجل التحديثات.' }
        }
        $controls.Primary.Visibility='Collapsed'
        $controls.Intro.Text=$panel.Summary
        $controls.Status.Text=Get-DText 'Previous scan cleared. Choose Scan again for fresh results.' 'تم مسح الفحص السابق. اختر إعادة الفحص لعرض نتائج جديدة.'
        $panel.Ready=@()
        $panel.Data=$null
        $panel.Issues=@()
        foreach ($id in 'Updates','Devices','Problems') { $controls[$id].IsEnabled=$false }
        Set-ListMessage $panel.Summary
        return
    }
    if (!$panel.Job) { return }
    $controls.Status.Text=$panel.Tracker.Status
    if (!$panel.Job.IsCompleted) { return }
    try {
        $result=@($panel.Pipe.EndInvoke($panel.Job))
        if ($panel.Pipe.Streams.Error.Count) { throw $panel.Pipe.Streams.Error[0].Exception }
        if ($result.Count -ne 1) { throw (Get-DText 'Unexpected Windows response.' 'استجابة غير متوقعة من ويندوز.') }
        Close-DriverWorker
        if ($panel.Mode -eq 'Scan') {
            foreach ($id in 'Updates','Devices','Problems') { $controls[$id].IsEnabled=$true }
            Show-DriverScan $result[0]
        } else { Show-DriverResult $result[0] }
    } catch {
        $problem=$_.Exception.GetBaseException().Message
        Close-DriverWorker
        Show-DriverFailure $problem
    }
})
$controls.Updates.Add_Click({ Show-DriverTab 'Updates' })
$controls.Problems.Add_Click({ Show-DriverTab 'Problems' })
$controls.Devices.Add_Click({ Show-DriverTab 'Devices' })
$controls.Refresh.Add_Click({ Start-DriverWorker 'Scan' })
$controls.Search.Add_TextChanged({ $filterTimer.Stop(); $filterTimer.Start() })
$filterTimer.Add_Tick({ $filterTimer.Stop(); if ($panel.Tab -eq 'Devices' -and $panel.Data -and !$panel.Job) { Show-DriverTab 'Devices' } })
$controls.Optional.Add_Click({
    try { Start-Process 'ms-settings:windowsupdate-optionalupdates' }
    catch { $controls.Status.Text=Get-DText 'Open Windows Update in Settings.' 'افتح تحديثات ويندوز من الإعدادات.' }
})
$controls.BackupFolder.Add_Click({
    if (!$panel.Folder) { return }
    # A read-only path is shown as well, so the user can copy it for recovery.
    try { Start-Process -FilePath (Join-Path ([Environment]::GetFolderPath('Windows')) 'explorer.exe') -ArgumentList ('"' + $panel.Folder + '"') }
    catch { $controls.Status.Text=Get-DText 'Copy the path below into File Explorer.' 'انسخ المسار أدناه إلى مستكشف الملفات.' }
})
$controls.Primary.Add_Click({
    if ($TestUI -or $panel.Job -or $panel.Child) { return }
    if (!$adminReview) { Start-DriverReview; return }
    $keys=@($panel.Picks | Where-Object { $_.IsChecked } | ForEach-Object { $_.Tag })
    if ($keys.Count) { Start-DriverWorker 'Install' $keys }
})
$controls.CloseDriver.Add_Click({ $dialog.Close() })
$dialog.Add_Closing({
    param($sender,$ev)
    if ($panel.Job -or $panel.Child) {
        $ev.Cancel=$true
        $controls.Status.Text=Get-DText 'Wait for the active task or close the separate review window.' 'انتظر انتهاء العملية أو أغلق نافذة المراجعة المنفصلة.'
    }
})

if ($TestUI) {
    $demo=[pscustomobject]@{Title='Sample audio'; Detail='1.2.3'; Note=''; Problem=$true; Missing=$true; Tags='audio'; Eligible=$true; Key='test'}
    Show-DriverScan ([pscustomobject]@{Devices=@($demo); Offers=@($demo); ErrorText=''})
    if (!$controls.Primary.IsEnabled -or $controls.Rows.Children.Count -ne 1) { throw 'Driver update layout failed.' }
    Show-DriverTab 'Problems'
    if ($controls.Rows.Children.Count -ne 1) { throw 'Device problem missing.' }
    $controls.Search.Text='audio'
    Show-DriverTab 'Devices'
    if ($controls.Rows.Children.Count -ne 1) { throw 'Device search failed.' }
    $controls.Rows.Children.Clear()
    Add-DriverRow $demo -Pick
    $panel.Picks[0].IsChecked=$false
    Update-DriverCount
    if ($controls.Primary.IsEnabled) { throw 'Empty selection allowed.' }
    $filterTimer.Stop()
    $dialog.Close()
    'Driver window smoke check passed.'
    return
}
$dialog.Add_Loaded({ Start-DriverWorker 'Scan' })
try { [void]$dialog.ShowDialog() }
finally { $filterTimer.Stop(); $poll.Stop() }
if ($adminReview) { exit $panel.Exit }
$panel.Summary
