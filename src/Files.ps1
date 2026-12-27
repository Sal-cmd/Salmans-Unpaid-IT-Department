# File operations use literal local paths. No deletions or overwrites.
function New-BackupName([string]$Kind) {
    'SalmanIT-{0}-{1}-{2}' -f $Kind,(Get-Date -Format 'yyyyMMdd-HHmmss'),[guid]::NewGuid().ToString('N').Substring(0,8)
}

function Write-NewText([string]$Path,[string]$Text) {
    $bytes = [Text.UTF8Encoding]::new($false).GetBytes($Text)
    $stream = [IO.File]::Open($Path,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
    try { $stream.Write($bytes,0,$bytes.Length) } finally { $stream.Dispose() }
}

function Test-SkipItem([IO.FileSystemInfo]$Item) {
    $mask = [IO.FileAttributes]::ReparsePoint -bor [IO.FileAttributes]::Offline
    return (($Item.Attributes -band $mask) -ne 0)
}

function Resolve-LocalFolder([string]$Path) {
    if ($Path -notmatch '^[A-Za-z]:\\' -or $Path.Contains('"')) {
        throw (Get-Text 'Choose a folder on a local or external drive.' 'اختر مجلداً على قرص محلي أو خارجي.')
    }
    $dir = [IO.DirectoryInfo]::new($Path)
    $drive = [IO.DriveInfo]::new($dir.Root.FullName)
    if (!$dir.Exists -or $drive.DriveType -notin @('Fixed','Removable')) {
        throw (Get-Text 'Use an existing local or external folder.' 'استخدم مجلداً موجوداً على قرص محلي أو خارجي.')
    }
    $node = $dir
    while ($null -ne $node) {
        if (Test-SkipItem $node) {
            throw (Get-Text 'Choose a local folder outside links and offline cloud folders.' 'اختر مجلداً محلياً خارج الروابط ومجلدات السحابة غير المتاحة.')
        }
        $node = $node.Parent
    }
    return $dir.FullName
}

function Test-WithinFolder([string]$ChildPath,[string]$ParentPath) {
    $prefix = [IO.Path]::GetFullPath($ParentPath).TrimEnd('\') + '\'
    $full = [IO.Path]::GetFullPath($ChildPath).TrimEnd('\') + '\'
    return $full.StartsWith($prefix,[StringComparison]::OrdinalIgnoreCase)
}

function Get-SavePlan([string]$Source,[string]$Target,[switch]$SkipSpaceCheck) {
    $Source = Resolve-LocalFolder $Source
    $Target = Resolve-LocalFolder $Target
    if ([IO.Path]::GetPathRoot($Source) -eq $Source -or (Test-WithinFolder $Target $Source)) {
        throw (Get-Text 'Choose a specific save folder and a destination outside it.' 'اختر مجلد حفظ محدداً ومكاناً للنسخة خارجه.')
    }
    $prefix = $Source.TrimEnd('\') + '\'
    $stack = [Collections.Generic.Stack[IO.DirectoryInfo]]::new()
    $stack.Push([IO.DirectoryInfo]::new($Source))
    $files = [Collections.Generic.List[object]]::new()
    [long]$size = 0
    $folders = 0
    while ($stack.Count) {
        $cur = $stack.Pop()
        $folders++
        if ($folders -gt 10000 -or (Test-SkipItem $cur)) {
            throw (Get-Text 'Folder count exceeded the limit or a link was found. Pick a smaller local folder.' 'تجاوز عدد المجلدات الحد أو وُجد رابط. اختر مجلداً محلياً أصغر.')
        }
        foreach ($item in $cur.EnumerateFileSystemInfos()) {
            if (Test-SkipItem $item) {
                throw ((Get-Text 'Cannot back up a link or offline file. Choose a local copy.' 'تعذر نسخ رابط أو ملف غير متاح محلياً. اختر نسخة محلية.') + ' ' + $item.FullName)
            }
            if ($item -is [IO.DirectoryInfo]) { $stack.Push($item); continue }
            $size += $item.Length
            if ($files.Count -ge 50000 -or $size -gt 20GB) {
                throw (Get-Text 'Choose a smaller folder. The limit is 50,000 files and 20 GiB per backup.' 'اختر مجلداً أصغر. الحد هو 50 ألف ملف و20 جيبي بايت لكل نسخة.')
            }
            $files.Add([pscustomobject]@{
                Relative = $item.FullName.Substring($prefix.Length)
                Size = $item.Length
                Modified = $item.LastWriteTimeUtc.Ticks
            })
        }
    }
    if ($files.Count -eq 0) { throw (Get-Text 'No files found. Pick the folder containing your saves.' 'لم نجد ملفات. اختر المجلد الذي يحتوي على ملفات الحفظ.') }
    $disk = [IO.DriveInfo]::new([IO.Path]::GetPathRoot($Target))
    if (!$SkipSpaceCheck -and $disk.AvailableFreeSpace -lt ($size + 16MB)) { throw (Get-Text 'Not enough free space.' 'ما فيه مساحة كافية. اختر قرص ثاني فيه مساحة أكثر.') }
    [pscustomobject]@{ Source=$Source; Target=$Target; Files=$files; Bytes=$size }
}

function Copy-SavePlan($Plan) {
    $name = New-BackupName 'Saves'
    $target = Resolve-LocalFolder $Plan.Target
    $source = Resolve-LocalFolder $Plan.Source
    if (Test-WithinFolder $target $source) { throw (Get-Text 'Destination must be outside the source.' 'يجب أن يكون مكان النسخة خارج المجلد الأصلي.') }
    $final = Join-Path $target $name
    $part = $final + '.partial'
    $data = Join-Path $part 'files'
    if ([IO.Directory]::Exists($part) -or [IO.Directory]::Exists($final)) { throw (Get-Text 'Destination already exists.' 'مكان النسخة موجود مسبقاً.') }
    [void][IO.Directory]::CreateDirectory($data)
    $manifest = [Collections.Generic.List[string]]::new()
    try {
        foreach ($file in $Plan.Files) {
            $from = Join-Path $source $file.Relative
            $to = Join-Path $data $file.Relative
            if (!(Test-WithinFolder $from $source) -or !(Test-WithinFolder $to $data)) { throw (Get-Text 'A file is outside the selected folder.' 'أحد الملفات خارج المجلد المحدد.') }
            $origin = [IO.FileInfo]::new($from)
            $null = Resolve-LocalFolder $origin.DirectoryName
            if (!$origin.Exists -or (Test-SkipItem $origin) -or $origin.LastWriteTimeUtc.Ticks -ne $file.Modified -or $origin.Length -ne $file.Size) {
                throw ((Get-Text 'A source file changed. Close the game and retry.' 'تغيّر ملف أصلي. أغلق اللعبة وأعد المحاولة.') + ' ' + $file.Relative)
            }
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($to))
            [IO.File]::Copy($from,$to,$false)
            $originalHash = (Get-FileHash -LiteralPath $from -Algorithm SHA256 -ErrorAction Stop).Hash
            $copyHash = (Get-FileHash -LiteralPath $to -Algorithm SHA256 -ErrorAction Stop).Hash
            if (!$originalHash -or $originalHash -ne $copyHash) {
                throw ((Get-Text 'File verification failed.' 'فشل التحقق من الملف.') + ' ' + $file.Relative)
            }
            $manifest.Add($copyHash + '  ' + $file.Relative)
        }
        # Recheck the source list to detect saves created or removed during the copy.
        $again = Get-SavePlan -Source $source -Target $target -SkipSpaceCheck
        if ($again.Files.Count -ne $Plan.Files.Count) { throw (Get-Text 'The save folder changed during backup.' 'تغيّر مجلد الحفظ أثناء النسخ.') }
        $before = @{}
        foreach ($f in $Plan.Files) { $before[$f.Relative] = $f }
        foreach ($f in $again.Files) {
            $prev = $before[$f.Relative]
            if (!$prev -or $prev.Modified -ne $f.Modified -or $prev.Size -ne $f.Size) {
                throw (Get-Text 'The save folder changed during backup.' 'تغيّر مجلد الحفظ أثناء النسخ.')
            }
        }
        Write-NewText (Join-Path $part 'SHA256.txt') ($manifest -join [Environment]::NewLine)
        [IO.Directory]::Move($part,$final)
        return $final
    } catch {
        throw ((Get-Text 'Incomplete copy. Do not rely on this folder.' 'النسخة ناقصة. لا تحذف الملفات الأصلية ولا تعتمد على هذا المجلد.') + ' ' + $part + [Environment]::NewLine + $_.Exception.Message)
    }
}

function Invoke-SaveGuard {
    $source = Pick-Folder (Get-Text 'Close the game. Select its local save folder, such as Saved Games, My Games or a Steam userdata game folder.' 'سكّر اللعبة واختر مجلد تخزيناتها، مثلاً داخل Saved Games أو My Games أو Steam userdata.')
    if (!$source) { return (Show-Cancelled) }
    $target = Pick-Folder (Get-Text 'Select a destination outside the save folder. Use a different drive before formatting.' 'وين تبي تحفظ النسخة؟ اختر مكان خارج المجلد الأصلي. إذا بتفرمت، اختر قرص ثاني.') $true
    if (!$target) { return (Show-Cancelled) }
    $plan = Get-SavePlan $source $target
    $summary = (Get-Text 'Copy and verify all files in this folder?' 'هل تريد نسخ جميع الملفات في هذا المجلد والتحقق منها؟')
    $summary += [Environment]::NewLine + (Get-Text 'From' 'المصدر') + [Environment]::NewLine + $source
    $summary += [Environment]::NewLine + (Get-Text 'To' 'مكان النسخة') + [Environment]::NewLine + $target
    $summary += [Environment]::NewLine + (Get-Text 'Files' 'الملفات') + ('  {0}  /  {1:N2} MiB' -f $plan.Files.Count,($plan.Bytes/1MB))
    $summary += [Environment]::NewLine + (Get-Text 'Keep this private. A game folder can include settings and personal data.' 'احتفظ بالنسخة لنفسك. قد يحتوي المجلد على إعدادات وبيانات شخصية.')
    if (!(Confirm-Task $summary)) { return (Show-Cancelled) }
    $saved = Copy-SavePlan $plan
    (Get-Text 'Verified files' 'عدد الملفات المطابقة') + '   ' + $plan.Files.Count
    $saved
    Get-Text 'Before formatting, check the files folder on a different drive. Keep SHA256.txt with it.' 'قبل الفورمات، تأكد أن ملفاتك موجودة في مجلد files على قرص ثاني. احتفظ بملف SHA256.txt معه.'
}

function Export-Drivers {
    $target = Pick-Folder (Get-Text 'Choose a local or external drive for the driver packages.' 'اختر قرصاً محلياً أو خارجياً لحزم التعريفات.') $true
    if (!$target) { return (Show-Cancelled) }
    $final = Join-Path $target (New-BackupName 'Drivers')
    $part = $final + '.partial'
    $question = Get-Text 'Export third-party driver packages here with Windows PnPUtil? This may use several GiB and requires administrator approval.' 'تبي تحفظ نسخة من التعريفات في هذا المجلد؟ تحتاج مساحة كافية وموافقة المسؤول. إذا ناوي تفرمت، اختر قرص ثاني.'
    if (!(Confirm-Task ($question + [Environment]::NewLine + $final))) { return (Show-Cancelled) }
    if ([IO.Directory]::Exists($part) -or [IO.Directory]::Exists($final)) { throw (Get-Text 'Destination already exists.' 'المجلد موجود مسبقاً.') }
    [void][IO.Directory]::CreateDirectory($part)
    try {
        # Native arguments go straight to PnPUtil. No command interpreter is involved.
        $arguments = '/export-driver * "' + $part + '"'
        $job = Start-Process -FilePath (Join-Path $system 'pnputil.exe') -WorkingDirectory $system -ArgumentList $arguments -Verb RunAs -PassThru -Wait
        if ($job.ExitCode -ne 0) { throw ('PnPUtil  ' + $job.ExitCode) }
        $inf = @(Get-ChildItem -LiteralPath $part -Recurse -File -Filter '*.inf' -ErrorAction Stop)
        if (!$inf.Count) { throw (Get-Text 'No INF files were exported.' 'لم تُصدّر ملفات INF.') }
        [IO.Directory]::Move($part,$final)
        (Get-Text 'Exported INF files' 'عدد ملفات INF المصدّرة') + '   ' + $inf.Count
        $final
        Get-Text 'Keep a copy on another drive before reinstalling Windows.' 'احتفظ بنسخة على قرص آخر قبل إعادة تثبيت ويندوز.'
    } catch {
        throw ((Get-Text 'Export incomplete. Do not rely on this folder.' 'نسخة التعريفات ناقصة. لا تعتمد على هذا المجلد.') + ' ' + $part + [Environment]::NewLine + $_.Exception.Message)
    }
}


function Measure-Storage([string]$Folder, [int]$Limit = 200000) {
    $root = Resolve-LocalFolder $Folder
    $prefix = $root.TrimEnd('\') + '\'
    $stack = [Collections.Generic.Stack[IO.DirectoryInfo]]::new()
    $stack.Push([IO.DirectoryInfo]::new($root))
    $sizes = @{}
    $games = @{}
    $largest = [Collections.Generic.List[object]]::new()
    $watch = [Diagnostics.Stopwatch]::StartNew()
    $seen = 0
    $count = 0
    $skip = 0
    $partial = $false
    [long]$total = 0
    while ($stack.Count -gt 0 -and !$partial) {
        $dir = $stack.Pop()
        try {
            if (Test-SkipItem $dir) { $skip++; continue }
            $game = ''
            if ($dir.FullName -match '\\steamapps\\common\\([^\\]+)(?:\\|$)') { $game = $Matches[1] }
            foreach ($item in $dir.EnumerateFileSystemInfos()) {
                if ($seen -ge $Limit -or $watch.Elapsed.TotalSeconds -ge 90) { $partial = $true; break }
                $seen++
                if (Test-SkipItem $item) { $skip++; continue }
                if ($item -is [IO.DirectoryInfo]) { $stack.Push($item); continue }
                $bytes = [long]$item.Length
                $name = $item.FullName.Substring($prefix.Length)
                $count++
                $total += $bytes
                $slash = $name.IndexOf('\')
                if ($slash -gt 0) {
                    $key = $name.Substring(0,$slash)
                    $sizes[$key] = [long]$sizes[$key] + $bytes
                }
                if ($game) { $games[$game] = [long]$games[$game] + $bytes }
                if ($largest.Count -lt 10 -or $bytes -gt $largest[9].Size) {
                    $row = [pscustomobject]@{ Name=$name; Size=$bytes }
                    $i = 0
                    while ($i -lt $largest.Count -and $largest[$i].Size -ge $bytes) { $i++ }
                    $largest.Insert($i,$row)
                    if ($largest.Count -gt 10) { $largest.RemoveAt(10) }
                }
            }
        } catch { $skip++ }
    }
    [pscustomobject]@{ Folders=$sizes; Steam=$games; Largest=$largest; Files=$count; Total=$total; Partial=$partial; Skipped=$skip }
}

function Format-SizeLine([long]$Size,[string]$Label) {
    if ($Size -ge 1GB) { return ('{0,8:N2} GiB   {1}' -f ($Size/1GB),$Label) }
    if ($Size -ge 1MB) { return ('{0,8:N2} MiB   {1}' -f ($Size/1MB),$Label) }
    return ('{0,8:N1} KiB   {1}' -f ($Size/1KB),$Label)
}

function Show-Storage {
    $folder = Pick-Folder (Get-Text 'Choose a folder or Steam library to scan. No files will be deleted.' 'اختر مجلداً أو مكتبة Steam للفحص. لن يُحذف أي ملف.')
    if (!$folder) { return (Show-Cancelled) }
    $stats = Measure-Storage $folder
    $folder
    (Get-Text 'Files scanned' 'ملفات مفحوصة') + ('   {0:N0}    /   {1:N2} GiB' -f $stats.Files,($stats.Total/1GB))
    if ($stats.Partial) { Get-Text 'Partial scan. The time or item limit was reached. Try a smaller folder.' 'الفحص جزئي بسبب حد الوقت أو عدد العناصر. اختر مجلداً أصغر.' }
    if ($stats.Skipped) { (Get-Text 'Skipped links, offline items or inaccessible locations' 'روابط أو عناصر غير متاحة أو مواقع تعذر الوصول إليها') + '   ' + $stats.Skipped }
    if ($stats.Steam.Count) {
        ''
        Format-Heading (Get-Text 'Steam game folders' 'مجلدات ألعاب Steam')
        foreach ($pair in ($stats.Steam.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10)) {
            Format-SizeLine $pair.Value $pair.Key
        }
        Get-Text 'Review play history and uninstall through Steam.' 'راجع سجل اللعب وأزل التثبيت عبر Steam.'
    }
    if ($stats.Folders.Count) {
        ''
        Format-Heading (Get-Text 'Largest subfolders' 'أكبر المجلدات')
        foreach ($pair in ($stats.Folders.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10)) {
            Format-SizeLine $pair.Value $pair.Key
        }
    }
    if ($stats.Files) {
        ''
        Format-Heading (Get-Text 'Largest files' 'أكبر الملفات')
        foreach ($entry in $stats.Largest) { Format-SizeLine $entry.Size $entry.Name }
    }
    ''
    Get-Text 'These are logical sizes. Hard links, compression and skipped items can affect totals.' 'هذه أحجام تقديرية وقد تختلف بسبب الروابط أو الضغط أو العناصر التي تم تخطيها.'
}

