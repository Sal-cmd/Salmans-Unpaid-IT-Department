# One outstanding async request per target, sampled by a WPF timer on its STA.
function New-PingTrack([string]$Address) {
    @{Address=$Address; Count=0; Lost=0; Sum=0.0; Peak=0; Delta=0.0; Pairs=0; Last=-1
      Recent=[Collections.Generic.Queue[int]]::new(); Sender=$null; Pending=$null}
}

function Add-PingReading($Track,[int]$Milliseconds) {
    $Track.Count++
    if ($Milliseconds -lt 0) { $Track.Lost++ }
    else {
        $Track.Sum += $Milliseconds
        $Track.Peak=[Math]::Max([int]$Track.Peak,$Milliseconds)
        if ($Track.Last -ge 0) {
            $Track.Delta += [Math]::Abs($Milliseconds-$Track.Last)
            $Track.Pairs++
        }
    }
    $Track.Last=$Milliseconds
    $Track.Recent.Enqueue($Milliseconds)
    if ($Track.Recent.Count -gt 60) { [void]$Track.Recent.Dequeue() }
}

function Get-TrackText($Track) {
    if (!$Track.Address) { return (Get-Text 'Router not detected. Internet test still available.' 'ما لقينا الراوتر. تقدر تفحص الإنترنت.') }
    if (!$Track.Count) { return (Get-Text 'Waiting for samples' 'بانتظار القراءات') }
    $ok=$Track.Count-$Track.Lost
    $avg=if ($ok) { '{0:N1}' -f ($Track.Sum/$ok) } else { '—' }
    $jitter=if ($Track.Pairs) { '{0:N1}' -f ($Track.Delta/$Track.Pairs) } else { '—' }
    $peak=if ($ok) { $Track.Peak } else { '—' }
    $current=if ($Track.Last -lt 0) { '—' } else { $Track.Last }
    $fmt=Get-Text 'Now {0} ms    Avg {1} ms    Peak {2} ms    Jitter {3} ms    Unanswered {4:P1} ({5}/{6})' 'الآن {0} م ث    المتوسط {1}    الأعلى {2}    التذبذب {3}    بدون رد {4:P1} ({5}/{6})'
    $fmt -f $current,$avg,$peak,$jitter,($Track.Lost/$Track.Count),$Track.Lost,$Track.Count
}

function Show-Plot($Canvas,$Track,[string]$Shade,[double]$Ceiling) {
    $Canvas.Children.Clear()
    $width=$Canvas.ActualWidth
    if ($width -lt 10) { return }
    $slot=$width/60
    $index=60-$Track.Recent.Count
    foreach ($ms in $Track.Recent) {
        $bar=[Windows.Shapes.Rectangle]::new()
        $bar.Width=[Math]::Max(1.0,$slot-2)
        $bar.Height=if ($ms -lt 0) { 100 } else { [Math]::Max(3.0,100.0*$ms/$Ceiling) }
        $bar.Fill=if ($ms -lt 0) { '#FF9090' } else { $Shade }
        $bar.ToolTip=if ($ms -lt 0) { Get-Text 'No reply' 'بدون رد' } else { "$ms ms" }
        [Windows.Controls.Canvas]::SetLeft($bar,$index*$slot)
        [Windows.Controls.Canvas]::SetBottom($bar,0)
        [void]$Canvas.Children.Add($bar)
        $index++
    }
}

function Show-LiveWindow([switch]$TestUI) {
    Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
    [xml]$doc=Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot 'Live.xaml')
    $reader=[Xml.XmlNodeReader]::new($doc)
    try { $view=[Windows.Markup.XamlReader]::Load($reader) } finally { $reader.Dispose() }
    $view.FlowDirection=Get-Text 'LeftToRight' 'RightToLeft'
    $view.Width=[Math]::Min($view.Width,[Windows.SystemParameters]::WorkArea.Width)
    $view.Height=[Math]::Min($view.Height,[Windows.SystemParameters]::WorkArea.Height)
    $v=@{}
    foreach ($key in 'TitleText','Note','Minutes','Go','Done','Clock','Status','HomeLabel','HomeStats','HomePlot','WebLabel','WebStats','WebPlot','Foot') {
        $v[$key]=$view.FindName($key)
    }
    $view.Title=$v.TitleText.Text=Get-Text 'Live ping monitor' 'مراقبة البنق'
    $v.Note.Text=Get-Text 'Choose a duration. Start before a match or during lag. You can stop early and keep the results.' 'اختر المدة وابدأ قبل المباراة أو وقت التقطيع. تقدر توقف مبكرًا وتحتفظ بالنتيجة.'
    $v.HomeLabel.Text=Get-Text 'Router  /  Local connection' 'الراوتر  /  الشبكة المحلية'
    $v.WebLabel.Text=Get-Text 'Internet  /  Cloudflare 1.1.1.1' 'الإنترنت  /  كلاودفلير 1.1.1.1'
    $v.Go.Content=Get-Text 'Start' 'ابدأ'
    $v.Done.Content=Get-Text 'Close' 'إغلاق'
    $v.Status.Text=Get-Text 'Ready. No traffic until you click Start.' 'جاهز. يبدأ الاتصال بعد ما تضغط ابدأ.'
    $v.Clock.Text='00:00'
    [Windows.Automation.AutomationProperties]::SetName($v.Minutes,(Get-Text 'Test duration' 'مدة الفحص'))
    $lengths=@(5,10,15,30)
    foreach ($length in $lengths) { [void]$v.Minutes.Items.Add(("$length " + (Get-Text 'min' 'دقيقة'))) }
    $v.Minutes.SelectedIndex=0
    $watch=[Diagnostics.Stopwatch]::new()
    $model=@{Active=$false; Limit=0; Next=0; Tracks=@(); Failed=$false}
    $poll=[Windows.Threading.DispatcherTimer]::new()
    $poll.Interval=[TimeSpan]::FromMilliseconds(100)
    function Draw-Live {
        if (!$model.Tracks.Count) { return }
        $local=$model.Tracks[0]
        $net=$model.Tracks[1]
        $v.HomeStats.Text=Get-TrackText $local
        $v.WebStats.Text=Get-TrackText $net
        $high=(@($local.Recent.ToArray()) + @($net.Recent.ToArray()) + @(50) | Measure-Object -Maximum).Maximum
        $scale=[Math]::Ceiling($high/50)*50
        Show-Plot $v.HomePlot $local '#63E5C2' $scale
        Show-Plot $v.WebPlot $net '#94C5FF' $scale
        $v.Foot.Text=(Get-Text 'Last 60 samples, left to right · 0–{0} ms. Red means no reply, which can include filtering. Totals cover this run. Your game server may differ.' 'آخر ٦٠ قراءة من اليسار لليمين · من ٠ إلى {0} ملّي ثانية. الأحمر يعني ما وصل رد وقد يكون بسبب الحجب. الأرقام للفحص كامل، وبنق اللعبة ممكن يختلف.') -f $scale
    }
    function Stop-Live {
        $poll.Stop()
        $watch.Stop()
        $model.Active=$false
        foreach ($track in $model.Tracks) {
            if ($track.Sender) { $track.Sender.Dispose(); $track.Sender=$null; $track.Pending=$null }
        }
        $v.Minutes.IsEnabled=$true
        $v.Go.Content=Get-Text 'Run again' 'أعد الفحص'
        $v.Status.Text=Get-Text 'Stopped. Close to see the summary.' 'توقف الفحص. اضغط إغلاق عشان تشوف الملخص.'
    }
    function Step-Live {
        $elapsed=$watch.ElapsedMilliseconds
        $v.Clock.Text=$watch.Elapsed.ToString('mm\:ss')
        $changed=$false
        foreach ($t in $model.Tracks) {
            if ($t.Pending -and $t.Pending.IsCompleted) {
                $ms=-1
                try {
                    $answer=$t.Pending.GetAwaiter().GetResult()
                    if ($answer.Status -eq 'Success') { $ms=[int]$answer.RoundtripTime }
                } catch {}
                Add-PingReading $t $ms
                $t.Pending=$null
                $changed=$true
            }
        }
        if ($changed) { Draw-Live }
        if ($elapsed -ge $model.Limit) { Stop-Live; return }
        if ($elapsed -lt $model.Next) { return }
        $model.Next=$elapsed+1000
        foreach ($t in $model.Tracks) {
            if (!$t.Address -or $t.Pending) { continue }
            try { $t.Pending=$t.Sender.SendPingAsync([Net.IPAddress]::Parse($t.Address),850) }
            catch { Add-PingReading $t -1; Draw-Live }
        }
    }
    function Report-LiveError {
        Stop-Live
        $model.Failed=$true
        $v.Status.Text=Get-Text 'Test interrupted. Check your connection and try again.' 'تعذّر إكمال الفحص. تأكد من الاتصال وجرّب مرة ثانية.'
    }
    $v.Go.Add_Click({
        if ($model.Active) { Stop-Live; return }
        if ($TestUI) { return }
        try {
            $model.Limit=$lengths[$v.Minutes.SelectedIndex]*60000
            $model.Next=0
            $model.Failed=$false
            $model.Tracks=@((New-PingTrack (Get-LocalGateway)),(New-PingTrack '1.1.1.1'))
            foreach ($track in $model.Tracks) { if ($track.Address) { $track.Sender=[Net.NetworkInformation.Ping]::new() } }
            $model.Active=$true
            $v.Go.Content=Get-Text 'Stop' 'إيقاف'
            $v.Minutes.IsEnabled=$false
            $v.Status.Text=Get-Text 'Monitoring · one sample per second' 'الفحص شغّال · قراءة كل ثانية'
            Draw-Live
            $watch.Restart()
            $poll.Start()
        } catch { Report-LiveError }
    })
    $poll.Add_Tick({ if ($model.Active) { try { Step-Live } catch { Report-LiveError } } })
    $view.Add_SizeChanged({ Draw-Live })
    $view.Add_Closing({ Stop-Live })
    if ($TestUI) {
        $model.Tracks=@((New-PingTrack ''),(New-PingTrack '1.1.1.1'))
        foreach ($sample in 8,11,-1,60) { Add-PingReading $model.Tracks[1] $sample }
        $view.ShowInTaskbar=$false
        $view.ShowActivated=$false
        $view.WindowStartupLocation='Manual'
        $view.Left=-10000
        $view.Top=-10000
        $view.Show()
        $view.UpdateLayout()
        Draw-Live
        if ($v.WebPlot.Children.Count -ne 4 -or $v.Minutes.Items.Count -ne 4 -or $v.WebStats.Text -notmatch '60' -or $poll.IsEnabled) { throw 'Live monitor layout failed.' }
        # Simulate a completed request at the time limit. No sender exists or is needed.
        $source=[System.Threading.Tasks.TaskCompletionSource[object]]::new()
        $source.SetResult([pscustomobject]@{Status='Success'; RoundtripTime=23})
        $model.Tracks[1].Pending=$source.Task
        $model.Active=$true
        $model.Limit=0
        Step-Live
        if ($model.Active -or $poll.IsEnabled -or $model.Tracks[1].Last -ne 23 -or $v.WebPlot.Children.Count -ne 5) { throw 'Monitor timed stop failed.' }
        $view.Close()
        return
    }
    try { [void]$view.ShowDialog() } finally { Stop-Live }
    if ($model.Failed) { throw $v.Status.Text }
    if (!$model.Tracks.Count -or !$model.Tracks[1].Count) { return (Show-Cancelled) }
    $v.HomeLabel.Text
    $v.HomeStats.Text
    ''
    $v.WebLabel.Text
    $v.WebStats.Text
    ''
    Get-Text 'Jitter is the average change between consecutive replies. Unanswered probes can be filtered. This is not a game server test.' 'التذبذب هو متوسط فرق الوقت بين ردّين متتاليين. بعض الشبكات تحجب الفحص. هذا مو بنق سيرفر اللعبة.'
}
