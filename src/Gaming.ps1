# Shared by the desktop, command line and the offline fixtures.
. (Join-Path $PSScriptRoot 'GameCapture.ps1')
. (Join-Path $PSScriptRoot 'GameProfiles.ps1')
function Initialize-Frames {
    if (!('Mint12.Frames' -as [type])) {
        Add-Type -TypeDefinition ([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'GameMetrics.cs'))) -Language CSharp -ErrorAction Stop
    }
}
function ConvertTo-MintSamples($Readings,[double]$Seconds) {
    $rows=foreach ($row in ($Readings | Select-Object -First 180)) {
        $sample=@{}
        foreach ($k in 'At','Cpu','Gpu','Vram','Disk','Local','Web') {
            $value=$row.$k
            if ($value -isnot [double] -and $value -isnot [int] -and $value -isnot [long] -and $value -isnot [decimal]) {continue}
            if ([double]::IsNaN($value) -or [double]::IsInfinity($value) -or $value -lt -1 -or $value -gt 1e8) { continue }
            if ($k -in 'Cpu','Gpu' -and $value -gt 100) {continue}
            $sample[$k]=[double]$value
        }
        if ($sample.ContainsKey('At') -and $sample.At -ge -0.5 -and $sample.At -le $Seconds+0.5) { [pscustomobject]$sample }
    }
    $rows | Sort-Object At
}
function Import-FrameRun([string]$File) {
    $source=[IO.FileInfo]::new($File)
    if (!$source.Exists -or $source.Extension -ne '.csv' -or (Test-SkipItem $source)) { throw 'Header' }
    $null=Resolve-LocalFolder $source.DirectoryName
    $stats=[Mint12.Frames]::Read($source.FullName,0)
    $samples=@();$setup=$null
    $meta=[IO.Path]::ChangeExtension($source.FullName,'.mint.json')
    if ([IO.File]::Exists($meta) -and $source.Name -like 'SalmanIT-Frames-*') {
        try {
            $fi=[IO.FileInfo]::new($meta)
            if ($fi.Length -lt 512KB -and !(Test-SkipItem $fi)) {
                $items=[IO.File]::ReadAllText($meta) | ConvertFrom-Json
                if ($items.Schema -eq 2) {
                    if ($items.Frames -ne $stats.Count -or $items.FileHash -ne (Get-FileHash -LiteralPath $source.FullName -Algorithm SHA256).Hash) {throw 'Unmatched settings'}
                    $c=$items.Setup
                    if ($c -and $c.Game -is [string] -and $c.Game.Length -le 100 -and $c.Family -in 'Cod','Rivals','Other' -and $c.Route -is [string] -and $c.Route.Length -le 72 -and
                        ([string]$c.Target -match '^[0-9]{1,4}$') -and [int]$c.Target -ge 1 -and [int]$c.Target -le 1000 -and [string]$c.Cap -match '^[0-9]{1,4}$' -and [int]$c.Cap -le 1000 -and
                        $c.Generated -is [bool] -and $c.Detailed -is [bool] -and ($null -eq $c.Network -or $c.Network -is [bool]) -and [string]$c.Goal -match '^[01]$' -and $c.Note -is [string] -and $c.Note.Length -le 120 -and
                        $c.Screen -is [string] -and $c.Screen.Length -le 160 -and [string]$c.Length -match '^(30|60|120)$') { $setup=$c }
                    $items=$items.Samples
                }
                $samples=@(ConvertTo-MintSamples $items $stats.Seconds)
            }
        } catch { $samples=@() }
    }
    [pscustomobject]@{Stats=$stats; Samples=$samples; Path=$source.FullName; Source='File';RecordedSetup=$setup}
}
function Test-SameRecording($A,$B) {
    if (!$A.Path -or !$B.Path) { return $false }
    if ($A.Path -eq $B.Path) {return $true}
    try {
        $left=[IO.FileInfo]::new($A.Path);$right=[IO.FileInfo]::new($B.Path)
        if (!$left.Exists -or !$right.Exists -or $left.Length -gt 64MB -or $left.Length -ne $right.Length -or (Test-SkipItem $left) -or (Test-SkipItem $right)) {return $false}
        return ((Get-FileHash -Algorithm SHA256 -LiteralPath $A.Path).Hash -eq (Get-FileHash -Algorithm SHA256 -LiteralPath $B.Path).Hash)
    } catch {return $false}
}
function Get-MintExample([bool]$Second) {
    $stats=[Mint12.Frames]::Demo($Second)
    $samples=@(foreach ($i in 0..59) {
        $load=if ($stats.Peaks[$i] -gt 25) {99} else {71+$i%12}
        [pscustomobject]@{At=$i; Cpu=(38+$i%15); Gpu=$load; Vram=(6080+$i); Disk=(6+$i%6); Local=2; Web=(26+$i%5)}
    })
    [pscustomobject]@{Stats=$stats; Samples=$samples; Path=''; Source='Demo'}
}
function Get-DeltaNote($A,$B) {
    if (!$B) {return (Get-Text 'A is ready. Change one setting in the game. Repeat the same route for B.' 'خلصنا أ. غيّر إعداد واحد باللعبة وكرّر نفس المسار في ب.')}
    $issue=Get-PairIssue $A $B
    if ($issue) {return $issue}
    $message=Get-PairVerdict $A $B
    $line=Get-Text 'Avg {0:+0.0;-0.0;0} FPS   /   1% low {1:+0.0;-0.0;0} FPS   /   >25 ms {2:+0;-0;0}' 'متوسط {0:+0.0;-0.0;0} إطار   /   أبطأ ١٪ {1:+0.0;-0.0;0} إطار   /   فوق ٢٥ ملّي ثانية {2:+0;-0;0}'
    $message+[Environment]::NewLine+'B − A     '+($line -f ($B.Stats.Average-$A.Stats.Average),($B.Stats.Low-$A.Stats.Low),($B.Stats.Spikes-$A.Stats.Spikes))
}
function Get-PairVerdict($A,$B) {
    $gain=$B.Stats.Low-$A.Stats.Low
    $spikes=$B.Stats.Spikes-$A.Stats.Spikes
    $target=if ($A.Setup.Target) {[int]$A.Setup.Target} else {120}
    $rateA=60.0*$A.Stats.OverTwice($target)/$A.Stats.Seconds
    $rateB=60.0*$B.Stats.OverTwice($target)/$B.Stats.Seconds
    # Compare frequency as well as totals so a slightly longer capture has no automatic penalty.
    $change25=60.0*($B.Stats.Spikes/$B.Stats.Seconds-$A.Stats.Spikes/$A.Stats.Seconds)
    $message=if ([math]::Abs($gain) -lt ($A.Stats.Low*.03) -and [math]::Abs($spikes) -le 1 -and [math]::Abs($rateB-$rateA) -lt 2) {
        Get-Text 'Close result. Repeat before choosing.' 'النتيجة متقاربة. جرّب مرة ثانية.'
    } elseif ($gain -gt 0 -and $change25 -le 0.5 -and $rateB -le $rateA+0.5) {
        Get-Text 'B looks smoother. Repeat to confirm.' 'ب تبدو أسلس. كرّر عشان تتأكّد.'
    } elseif ($gain -lt 0 -and $change25 -ge -0.5 -and $rateA -le $rateB+0.5) {
        Get-Text 'A looks smoother. Try the original setting again.' 'أ تبدو أسلس. جرّب الإعداد الأول مرة ثانية.'
    } else {
        # At a high target the faster run can have more late frames simply
        # because it has more frames. State the observed difference without
        # recommending a winner when both averages are below half the target.
        $note=Get-Text 'Mixed result. Compare both runs again.' 'النتيجة متباينة. قارن التجربتين مرة ثانية.'
        $avgA=[math]::Round($A.Stats.Average,1)
        $avgB=[math]::Round($B.Stats.Average,1)
        if ([math]::Max($avgA,$avgB) -lt $target/2.0) {
            $lowA=[math]::Round($A.Stats.Low,1)
            $lowB=[math]::Round($B.Stats.Low,1)
            if ($avgB -gt $avgA -and $lowB -gt $lowA -and $B.Stats.P99Ms -le $A.Stats.P99Ms -and $B.Stats.Worst -le $A.Stats.Worst) {
                $note=Get-Text 'B led on FPS and 1% low. Both averaged under half the target.' 'متوسط الإطارات وأبطأ ١٪ أفضل في ب. المتوسط في التجربتين أقل من نصف الهدف.'
            } elseif ($avgA -gt $avgB -and $lowA -gt $lowB -and $A.Stats.P99Ms -le $B.Stats.P99Ms -and $A.Stats.Worst -le $B.Stats.Worst) {
                $note=Get-Text 'A led on FPS and 1% low. Both averaged under half the target.' 'متوسط الإطارات وأبطأ ١٪ أفضل في أ. المتوسط في التجربتين أقل من نصف الهدف.'
            }
        }
        $note
    }
    if ($A.Source -eq 'File' -and !$A.RecordedSetup) {
        $message=Get-Text 'CSV only. Confirm the same route and settings before deciding.' 'ملفات CSV فقط. تأكد من نفس المسار والإعدادات قبل القرار.'
    }
    $message
}
function Get-MonitorAdvice([int]$Rate,[int]$Target,[int]$Cap) {
    $msg=@()
    if ($Rate -le 1) { $msg+=Get-Text 'Check the selected screen in Advanced display.' 'تأكّد من تردد الشاشة في العرض المتقدم.' }
    elseif ($Target -gt $Rate) { $msg+=Get-Text 'Your target exceeds the screen refresh rate. Check Advanced display.' 'هدفك أعلى من تردد الشاشة. راجع العرض المتقدم.' }
    else { $msg+=Get-Text 'The selected refresh rate covers your target.' 'تردد الشاشة يغطي هدفك.' }
    if ($Cap -gt 0 -and $Cap -lt $Target) { $msg+=Get-Text 'The cap you entered is below your target. Check the in-game FPS limit.' 'الحد اللي كتبته أقل من هدفك. راجع حد الإطارات داخل اللعبة.' }
    if (!$Cap) { $msg+=Get-Text 'Game limit unknown or off.' 'حد اللعبة غير معروف أو مطفي.' }
    $msg -join ' '
}
function Get-TuneAdvice([int]$Goal,$Run,[int]$Target) {
    if ($Goal -eq 1) {
        if ($Run -and $Run.Stats.Low -lt $Target) {return (Get-Text 'Quality · Keep textures. Try lowering shadows one step first. Restore that step if you see no benefit.' 'الجودة · خلّ الخامات وجرّب خفض الظلال درجة. رجّعها إذا ما شفت فرق.')}
        return (Get-Text 'Quality · Try one higher texture setting. If video memory fills or hitching rises, switch back.' 'الجودة · ارفع الخامات درجة وحدة. إذا امتلأت ذاكرة الكرت أو زاد التقطيع رجّعها.')
    }
    if ($Run -and $Run.Stats.Average -ge $Target -and $Run.Stats.Spikes -gt 0) {
        return (Get-Text 'Smoothness · Try a steady in-game cap near your target. Peak FPS may drop. Compare the spikes, then restore the old cap if needed.' 'السلاسة · جرّب حد قريب من هدفك. ممكن تقل أعلى إطارات. قارن التقطيع ورجّع الحد القديم عند الحاجة.')
    }
    Get-Text 'Smoothness · Lower shadows one step. Some detail may be lost. Repeat the same route and undo the change if it does not help.' 'السلاسة · نزّل الظلال درجة. ممكن تقل التفاصيل. كرّر نفس المسار وارجع للإعداد السابق إذا ما فاد.'
}
function Get-SampleAt($Run,[int]$Second) {
    $diff=1.6; $near=$null
    foreach ($s in $Run.Samples) {
        $gap=[math]::Abs([double]$s.At-($Second+0.5))
        if ($gap -lt $diff) {$near=$s;$diff=$gap}
    }
    $near
}
function Get-PingHint($Run,[int]$Second) {
    $s=Get-SampleAt $Run $Second
    $slow=$Run.Stats.Peaks[$Second] -gt 25
    $web=@($Run.Samples | Where-Object {$null -ne $_.Web -and $_.Web -ge 0} | ForEach-Object {[double]$_.Web} | Sort-Object)
    $routerSeries=@($Run.Samples | Where-Object {$null -ne $_.Local -and $_.Local -ge 0} | ForEach-Object {[double]$_.Local} | Sort-Object)
    $frameMsg=if ($slow) {Get-Text 'Slow frame.' 'إطار بطيء.'} else {Get-Text 'No frame over 25 ms here.' 'ما فيه إطار فوق 25 ملّي ثانية هنا.'}
    if (!$s -or $null -eq $s.Web -or $s.Web -lt 0 -or $web.Count -lt 5) {
        return $frameMsg+' '+(Get-Text 'Too few internet replies here to judge lag.' 'ما عندنا ردود إنترنت كافية للحكم على البنق.')
    }
    if ($routerSeries.Count -ge 5 -and $s.Local -gt $routerSeries[[int][math]::Floor($routerSeries.Count/2)]+15) {
        return $frameMsg+' '+(Get-Text 'Router ping rose too. Check the local connection.' 'بنق الراوتر ارتفع. راجع الشبكة المحلية.')
    }
    if ($s.Web -gt $web[[int][math]::Floor($web.Count/2)]+25) {
        return $frameMsg+' '+(Get-Text 'Internet ping rose. Compare with in-game ping.' 'ارتفع بنق الإنترنت. قارنه مع بنق اللعبة.')
    }
    $frameMsg+' '+(Get-Text 'No large internet jump nearby. Game ping can differ.' 'ما فيه ارتفاع كبير ببنق الإنترنت حول هالوقت. بنق اللعبة ممكن يختلف.')
}
function Save-GamePlan($Plan,$Run) {
    $folder=Get-MintFolder 'Profiles'
    $score=$null
    if ($Run -and $Run.Source -ne 'Demo') {
        $score=[pscustomobject]@{Game=$Run.Stats.App;Fps=[math]::Round($Run.Stats.Average,1);Low=[math]::Round($Run.Stats.Low,1);Spikes=$Run.Stats.Spikes;Seconds=[math]::Round($Run.Stats.Seconds,1)}
    }
    $record=[pscustomobject]@{Schema=1;Saved=(Get-Date -Format 'yyyy-MM-dd HH:mm:ss');Setup=$Plan;Score=$score}
    $path=Join-Path $folder ((New-BackupName 'Game')+'.json')
    Write-NewText $path ($record | ConvertTo-Json -Depth 4)
    $path
}
function Read-GamePlans {
    $folder=Get-MintFolder 'Profiles'
    foreach ($f in (Get-ChildItem -LiteralPath $folder -Filter 'SalmanIT-Game-*.json' -File | Sort-Object LastWriteTimeUtc -Descending | Select-Object -First 200)) {
        if ($f.Length -gt 16KB -or (Test-SkipItem $f)) {continue}
        try {
            $item=[IO.File]::ReadAllText($f.FullName) | ConvertFrom-Json
            $p=$item.Setup
            if ($null -eq $p -or [string]$p.Goal -notmatch '^[01]$' -or [string]$p.Target -notmatch '^[0-9]{1,4}$') {continue}
            if ($p.Family -and $p.Family -notin 'Cod','Rivals','Other') {continue}
            if ($null -ne $p.Route -and ($p.Route -isnot [string] -or $p.Route.Length -gt 72)) {continue}
            if ($null -ne $p.Generated -and $p.Generated -isnot [bool]) {continue}
            if ($null -ne $p.Detailed -and $p.Detailed -isnot [bool]) {continue}
            if ($null -ne $p.Network -and $p.Network -isnot [bool]) {continue}
            if ($item.Schema -eq 1 -and $p.Game -is [string] -and $p.Game.Length -gt 0 -and $p.Game.Length -le 100 -and [int]$p.Target -ge 1 -and [int]$p.Target -le 1000 -and $null -ne $p.Cap -and [string]$p.Cap -match '^\d{1,4}$' -and [int]$p.Cap -le 1000 -and [int]$p.Goal -in 0,1 -and $p.Note -is [string] -and $p.Note.Length -le 120 -and $p.Screen -is [string] -and $p.Screen.Length -le 160 -and [int]$p.Length -in 30,60,120) { $item }
        } catch {}
    }
}
