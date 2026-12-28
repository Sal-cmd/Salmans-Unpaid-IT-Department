# Named versions only. A failed source stays unavailable instead of reporting removals.
function Get-InstalledTitles {
    foreach ($root in @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
                         'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall',
                         'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall')) {
        if (!(Test-Path -LiteralPath $root -ErrorAction Stop)) { continue }
        foreach ($key in (Get-ChildItem -LiteralPath $root -ErrorAction Stop)) {
            $item = Get-ItemProperty -LiteralPath $key.PSPath -ErrorAction Stop
            if ($item.DisplayName -and $item.SystemComponent -ne 1) {
                '{0}  ·  {1}' -f $item.DisplayName,$item.DisplayVersion
            }
        }
    }
}

function Get-Inventory {
    $snap=[ordered]@{Schema=1; Time=(Get-Date -Format 'yyyy-MM-dd HH:mm:ss'); Windows=$null; Apps=$null; Drivers=$null; Updates=$null}
    try {
        $w=Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction Stop
        if ($w.CurrentBuild) { $snap.Windows=@('Build {0}.{1}' -f $w.CurrentBuild,$w.UBR) }
    } catch {}
    try {
        $titles=@(Get-InstalledTitles | Sort-Object -Unique)
        if ($titles.Count) { $snap.Apps=$titles }
    } catch {}
    try {
        $list=@(Get-CimInstance Win32_PnPSignedDriver -ErrorAction Stop |
            Where-Object { $_.DeviceName -and $_.DriverVersion } |
            ForEach-Object { '{0}  ·  {1}' -f $_.DeviceName,$_.DriverVersion } | Sort-Object -Unique)
        if ($list.Count) { $snap.Drivers=$list }
    } catch {}
    try {
        $fixes=@(Get-CimInstance Win32_QuickFixEngineering -ErrorAction Stop |
            Where-Object { $_.HotFixID } | ForEach-Object { [string]$_.HotFixID } | Sort-Object -Unique)
        if ($fixes.Count) { $snap.Updates=$fixes }
    } catch {}
    [pscustomobject]$snap
}

function Get-InventoryLabel([string]$Key) {
    switch ($Key) {
        Windows { Get-Text 'Windows build' 'إصدار ويندوز' }
        Apps { Get-Text 'Installed desktop apps' 'برامج سطح المكتب' }
        Drivers { Get-Text 'Drivers' 'التعريفات' }
        Updates { Get-Text 'Windows fixes' 'تحديثات ويندوز' }
    }
}

function Compare-Inventory($Before,$After) {
    $keys=@('Windows','Apps','Drivers','Updates')
    foreach ($snap in @($Before,$After)) {
        if ($snap.Schema -ne 1 -or $snap.Time -notmatch '^\d{4}-\d\d-\d\d \d\d:\d\d:\d\d$') {
            throw (Get-Text 'Cannot read the previous snapshot. Check the snapshot folder.' 'تعذّرت قراءة اللقطة السابقة. راجع مجلد اللقطات.')
        }
    }
    (Get-Text 'Previous' 'السابق') + '   ' + $Before.Time
    (Get-Text 'Current' 'الحالي') + '   ' + $After.Time
    Get-Text 'Compare the dates with the problem. A new version appears as an old entry and a new one.' 'قارن التواريخ بوقت المشكلة. إذا تغيّر إصدار بتشوف القديم والجديد.'
    foreach ($key in $keys) {
        ''
        Format-Heading (Get-InventoryLabel $key)
        if (!$Before.$key -or !$After.$key) {
            Get-Text 'Could not compare this section. A reading is missing.' 'ما قدرنا نقارن هالقسم لأن إحدى القراءتين ناقصة.'
            continue
        }
        $changes=@(Compare-Object -ReferenceObject @($Before.$key) -DifferenceObject @($After.$key))
        if (!$changes.Count) { Get-Text 'No changes found.' 'ما لقينا تغييرات.' }
        foreach ($row in $changes) {
            $prefix=if ($row.SideIndicator -eq '=>') { Get-Text '+ New' '+ جديد' } else { Get-Text '− Previous' '− سابق' }
            $prefix + '   ' + $row.InputObject
        }
    }
}

function Get-HistoryFolder {
    $root = [Environment]::GetFolderPath('LocalApplicationData')
    if (!$root) { throw (Get-Text 'Local profile unavailable.' 'مجلد المستخدم غير متاح.') }
    $path=Join-Path $root 'SalmanIT\Snapshots'
    if ([IO.Directory]::Exists($path)) { return (Resolve-LocalFolder $path) }
    return $path
}

function Save-Inventory($Snapshot,[string]$Folder) {
    if (!$Snapshot.Apps -and !$Snapshot.Windows -and !$Snapshot.Drivers -and !$Snapshot.Updates) {
        throw (Get-Text 'Nothing could be read. Snapshot not saved.' 'تعذّرت قراءة البيانات، ما حفظنا اللقطة.')
    }
    [void][IO.Directory]::CreateDirectory($Folder)
    $dest = Resolve-LocalFolder $Folder
    $file = Join-Path $dest ((New-BackupName 'Snapshot')+'.json')
    Write-NewText $file ($Snapshot | ConvertTo-Json -Depth 4 -Compress)
    return $file
}

function Invoke-Changes {
    $folder=Get-HistoryFolder
    $last=$null
    if ([IO.Directory]::Exists($folder)) {
        $last=Get-ChildItem -LiteralPath $folder -Filter 'SalmanIT-Snapshot-*.json' -File -ErrorAction Stop |
            Where-Object { !(Test-SkipItem $_) } | Sort-Object LastWriteTimeUtc,Name -Descending | Select-Object -First 1
    }
    if (!$last) {
        $ask=Get-Text 'Save your first snapshot here? It lists Windows, app, update and driver versions. Run this tool again later to compare. Only this PC stores the file.' 'نحفظ أول لقطة هنا؟ تشمل إصدارات ويندوز والبرامج والتحديثات والتعريفات. ارجع للأداة لاحقًا عشان تقارن. الملف يبقى على جهازك.'
        if (!(Confirm-Task ($ask+[Environment]::NewLine+$folder))) { return (Show-Cancelled) }
    }
    $now=Get-Inventory
    if ($last) {
        if ($last.Length -gt 8MB) { throw (Get-Text 'Snapshot is too large to read safely.' 'ملف اللقطة كبير جدًا.') }
        $previous=[IO.File]::ReadAllText($last.FullName) | ConvertFrom-Json
        Compare-Inventory $previous $now
        ''
        Get-Text 'Your baseline is unchanged. Save a new snapshot only when you want to compare from today.' 'حافظنا على اللقطة السابقة. احفظ لقطة جديدة إذا تبي المقارنة تبدأ من اليوم.'
        if ($AsUI) { return [pscustomobject]@{Kind='Inventory'; Snapshot=$now} }
    } else {
        $saved=Save-Inventory $now $folder
        Get-Text 'First snapshot saved. Come back after a change and press the same button to compare.' 'حفظنا أول لقطة. بعد أي تغيير ارجع واضغط نفس الزر عشان تقارن.'
        $saved
        foreach ($key in @('Windows','Apps','Drivers','Updates')) {
            $value=if ($now.$key) { @($now.$key).Count } else { Get-Text 'Unavailable' 'غير متاح' }
            (Get-InventoryLabel $key) + '   ' + $value
        }
    }
}
