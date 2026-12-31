# Desktop and command-line checks share one model. Missing readings stay unknown.
function Get-RestartHint {
    $unknown = $false
    foreach ($key in @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending',
                         'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired')) {
        try { if (Test-Path -LiteralPath $key -ErrorAction Stop) { return $true } }
        catch { $unknown = $true }
    }
    if (!$unknown) { return $false }
}

function Get-Readings([string]$Mode) {
    $r = @{FreeGB=$null; TotalGB=$null; MemoryGB=$null; AvailableGB=$null; Windows=$null
        Cpu=$null; Cards=@(); Rates=@(); Restart=$null; Drives=@(); Busy=@(); OnBattery=$null}
    try {
        $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
        if ($os.TotalVisibleMemorySize -gt 0) { $r.MemoryGB = $os.TotalVisibleMemorySize / 1MB }
        if ($null -ne $os.FreePhysicalMemory) { $r.AvailableGB = $os.FreePhysicalMemory / 1MB }
        if ($os.BuildNumber) { $r.Windows = '{0}  ·  {1}' -f $os.Caption,$os.BuildNumber }
    } catch {}
    try {
        $disk = [IO.DriveInfo]::new($env:SystemDrive)
        if ($disk.IsReady -and $disk.TotalSize -gt 0) {
            $r.FreeGB = $disk.AvailableFreeSpace / 1GB
            $r.TotalGB = $disk.TotalSize / 1GB
        }
    } catch {}
    if ($Mode -ne 'share') { $r.Restart = Get-RestartHint }
    if ($Mode -eq 'health') {
        try { $r.Drives = @(Get-PhysicalDisk -ErrorAction Stop | ForEach-Object { [string]$_.HealthStatus }) } catch {}
    } else {
        try {
            $gpu = @(Get-CimInstance Win32_VideoController -ErrorAction Stop)
            $r.Cards = @($gpu | Where-Object { $_.Name } | ForEach-Object { ('{0}  ·  {1}' -f $_.Name,$_.DriverVersion).Trim() })
            $r.Rates = @($gpu | Where-Object { $_.CurrentRefreshRate -gt 1 -and $_.CurrentRefreshRate -lt 1000 } |
                ForEach-Object { [int]$_.CurrentRefreshRate } | Sort-Object -Unique)
        } catch {}
    }
    if ($Mode -eq 'ready') {
        try {
            Add-Type -AssemblyName System.Windows.Forms
            $ac = [Windows.Forms.SystemInformation]::PowerStatus.PowerLineStatus
            if ($ac -ne 'Unknown') { $r.OnBattery = ($ac -eq 'Offline') }
        } catch {}
        try {
            $session = [Diagnostics.Process]::GetCurrentProcess().SessionId
            $r.Busy = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq $session -and $_.WorkingSet64 -gt 0 } |
                Group-Object ProcessName | ForEach-Object {
                    [pscustomobject]@{Name=$_.Name; MB=[int](($_.Group | Measure-Object WorkingSet64 -Sum).Sum/1MB)}
                } | Sort-Object MB -Descending | Select-Object -First 3)
        } catch {}
    }
    if ($Mode -eq 'share') {
        try { $r.Cpu = (Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1).Name } catch {}
    }
    return $r
}

function New-Reading([string]$Label,[string]$Value,[string]$Advice,[string]$Level) {
    $indicators = @{
        good=@('#63E5C2',(Get-Text 'OK' 'جيد'))
        check=@('#FFCE73',(Get-Text 'Check' 'راجع'))
        urgent=@('#FF9292',(Get-Text 'Attention' 'انتبه'))
        info=@('#96CCFF',(Get-Text 'Info' 'معلومة'))
        unknown=@('#BAC9D6',(Get-Text 'Unknown' 'غير متاح'))
    }
    $shade=$indicators[$Level]
    [pscustomobject]@{Level=$Level; Color=$shade[0]; Badge=$shade[1]; Label=$Label; Value=$Value; Advice=$Advice}
}

function Get-CheckCards($Reading,[switch]$Gaming) {
    $r = $Reading
    $na = Get-Text 'Reading unavailable' 'تعذّرت القراءة'
    if ($Gaming) {
        $label = Get-Text 'Display refresh' 'تردد الشاشة'
        $tip = Get-Text 'Expecting more? Check Settings → System → Display → Advanced display for the monitor you play on.' 'تتوقع تردد أعلى؟ من الإعدادات افتح النظام ثم العرض ثم العرض المتقدم واختر شاشة اللعب.'
        if (@($r.Rates).Count) {
            $level = if (($r.Rates | Measure-Object -Minimum).Minimum -le 60) { 'check' } else { 'info' }
            New-Reading $label (($r.Rates -join ' / ') + ' Hz') $tip $level
        } else { New-Reading $label $na $tip 'unknown' }
    }
    $label = Get-Text 'Available RAM' 'الذاكرة المتاحة'
    if ($null -ne $r.AvailableGB -and $r.MemoryGB -gt 0) {
        $level='good'
        if ($r.AvailableGB -lt 1) { $level='urgent' }
        elseif ($r.AvailableGB -lt 4) { $level='check' }
        $tip=if ($level -eq 'good') { Get-Text 'Compare this with the memory your game needs.' 'قارنها بالذاكرة المطلوبة للعبتك.' }
        else { Get-Text 'Save your work and close unused browser tabs before playing.' 'احفظ شغلك وسكّر صفحات المتصفح اللي ما تحتاجها قبل اللعب.' }
        New-Reading $label ('{0:N1} / {1:N1} GiB' -f $r.AvailableGB,$r.MemoryGB) $tip $level
    } else { New-Reading $label $na (Get-Text 'Check Task Manager → Performance → Memory.' 'راجع الذاكرة في أداء مدير المهام.') 'unknown' }
    $label = Get-Text 'Free on Windows drive' 'المتاح على قرص ويندوز'
    if ($null -ne $r.FreeGB -and $r.TotalGB -gt 0) {
        $level='good'
        if ($r.FreeGB -lt 5) { $level='urgent' }
        elseif ($r.FreeGB -lt 20) { $level='check' }
        $tip=if ($level -eq 'good') { Get-Text 'Check the game drive separately if it is different.' 'إذا اللعبة على قرص ثاني تأكد من مساحته بعد.' }
        else { Get-Text 'Use Find big files to review what takes up space.' 'افتح أداة الملفات الكبيرة وشوف وش آخذ المساحة.' }
        New-Reading $label ('{0:N1} / {1:N1} GiB' -f $r.FreeGB,$r.TotalGB) $tip $level
    } else { New-Reading $label $na (Get-Text 'Open This PC to review storage.' 'افتح هذا الكمبيوتر وراجع المساحة.') 'unknown' }
    $label = Get-Text 'Windows restart' 'إعادة تشغيل ويندوز'
    if ($null -eq $r.Restart) { New-Reading $label $na (Get-Text 'Check Windows Update.' 'راجع تحديثات ويندوز.') 'unknown' }
    elseif ($r.Restart) { New-Reading $label (Get-Text 'Pending' 'مطلوبة') (Get-Text 'Save your work and restart when convenient.' 'احفظ شغلك وأعد التشغيل في وقت مناسب.') 'check' }
    else { New-Reading $label (Get-Text 'No flag found' 'ما ظهر طلب') (Get-Text 'Checked Windows Update and Windows servicing.' 'فحصنا طلبات التحديث وصيانة ويندوز.') 'good' }
    if ($Gaming) {
        $label = Get-Text 'Power' 'الطاقة'
        if ($null -eq $r.OnBattery) { New-Reading $label $na (Get-Text 'On a laptop, check the charger.' 'إذا تستخدم لابتوب تأكد من الشاحن.') 'unknown' }
        elseif ($r.OnBattery) { New-Reading $label (Get-Text 'On battery' 'على البطارية') (Get-Text 'Plug in the charger before playing.' 'وصّل الشاحن قبل اللعب.') 'check' }
        else { New-Reading $label (Get-Text 'Plugged in' 'موصول بالكهرباء') (Get-Text 'Your PC reports external power.' 'الجهاز يتلقى طاقة خارجية.') 'good' }
        $label=Get-Text 'Largest apps by RAM' 'أكثر البرامج استخدامًا للذاكرة'
        if (@($r.Busy).Count) {
            $top = @($r.Busy | ForEach-Object { '{0}  {1:N0} MiB' -f $_.Name,$_.MB }) -join '   /   '
            New-Reading $label $top (Get-Text 'Approximate working sets. Check Task Manager before closing anything.' 'استهلاك تقريبي. راجع مدير المهام قبل تسكير أي برنامج.') 'info'
        } else { New-Reading $label $na (Get-Text 'Review apps in Task Manager.' 'راجع البرامج في مدير المهام.') 'unknown' }
    } else {
        $label=Get-Text 'Physical drives' 'حالة الأقراص'
        $drives=@($r.Drives)
        if ($drives -contains 'Unhealthy') {
            New-Reading $label (Get-Text 'Windows reports a problem' 'ويندوز رصد مشكلة') (Get-Text 'Check your backup and the drive maker''s diagnostics.' 'تأكد من نسختك الاحتياطية وافحص القرص بأداة الشركة.') 'urgent'
        } elseif ($drives -contains 'Warning') {
            New-Reading $label (Get-Text 'Windows warning' 'تحذير من ويندوز') (Get-Text 'Check your backup and review drive status.' 'تأكد من نسختك الاحتياطية وراجع حالة القرص.') 'check'
        } elseif (!$drives.Count -or @($drives | Where-Object { $_ -ne 'Healthy' }).Count) {
            New-Reading $label $na (Get-Text 'Check the drive in Windows Storage settings.' 'راجع القرص من إعدادات التخزين.') 'unknown'
        } else {
            New-Reading $label (Get-Text 'Healthy' 'جيدة') (Get-Text 'Windows status only. Keep an independent backup.' 'حسب قراءة ويندوز. احتفظ بنسخة احتياطية منفصلة.') 'good'
        }
    }
}

function Format-CheckCards($Cards) {
    foreach ($row in $Cards) {
        '[{0}]  {1}   {2}' -f $row.Badge,$row.Label,$row.Value
        $row.Advice
        ''
    }
}

# Construct from a fixed list of fields. Never copy raw task output, paths or event text.
function New-SupportText($Reading) {
    $unavailable=Get-Text 'Unavailable' 'غير متاح'
    function Field([string]$s) {
        if ([string]::IsNullOrWhiteSpace($s) -or $s.Length -gt 300 -or $s -match '[\\/@\r\n]|(?<!\d)(?:\d{1,3}\.){3}\d{1,3}\b' ) { return $unavailable }
        return $s.Trim()
    }
    # A CPU model may end with a clock speed such as " @ 2.60GHz".
    # Normalize only that suffix before rejecting addresses and paths.
    $processor=([string]$Reading.Cpu) -replace ' +@ +(?=\d+(?:[.,]\d+)? *(?:G|M)Hz *$)','  '
    $values=@((Get-Text 'Salman''s Unpaid IT Department · v1.2.0-beta.2' 'قسم سلمان للدعم الفني بدون راتب · 1.2')
        (Get-Text 'What happened? [add a short description]' 'وش صار؟ [اكتب وصف قصير]')
        (Get-Text 'When did it start? [add a time]' 'متى بدأت المشكلة؟ [اكتب الوقت]')
        ''
        ('Windows    ' + (Field $Reading.Windows))
        ('CPU    ' + (Field $processor)))
    if ($Reading.MemoryGB -gt 0) { $values += 'RAM    {0:N1} GiB' -f $Reading.MemoryGB }
    if ($null -ne $Reading.FreeGB) { $values += (Get-Text 'Free space' 'المساحة المتاحة') + ('    {0:N1} GiB' -f $Reading.FreeGB) }
    foreach ($gpu in $Reading.Cards) { $values += 'GPU    ' + (Field $gpu) }
    $rates=@($Reading.Rates | Where-Object { $_ -is [int] -and $_ -gt 1 -and $_ -lt 1000 })
    if ($rates.Count) { $values += (Get-Text 'Refresh' 'تردد الشاشة') + '    ' + ($rates -join ' / ') + ' Hz' }
    $values -join [Environment]::NewLine
}
