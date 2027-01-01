#requires -Version 5.1
param([ValidateSet('en','ar')][string]$Language='en',[switch]$TestUI)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Tools.ps1') -Task functions -Language $Language
. (Join-Path $PSScriptRoot 'Gaming.ps1')
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Windows.Forms
Initialize-Frames
. (Join-Path $PSScriptRoot 'GameReport.ps1')
[xml]$doc=Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot 'Gaming.xaml')
$reader=[Xml.XmlNodeReader]::new($doc)
try { $win=[Windows.Markup.XamlReader]::Load($reader) } finally {$reader.Dispose()}
$win.Width=[math]::Min($win.Width,[Windows.SystemParameters]::WorkArea.Width)
$win.Height=[math]::Min($win.Height,[Windows.SystemParameters]::WorkArea.Height)
$win.FlowDirection=Get-Text 'LeftToRight' 'RightToLeft'
$v=@{}
foreach ($n in $doc.SelectNodes('//*[@Name and not(ancestor::*[local-name()="ControlTemplate" or local-name()="DataTemplate"])]')) {
    $key=$n.GetAttribute('Name')
    $v[$key]=$win.FindName($key)
    if (!$v[$key]) {throw ('Gaming control missing '+$key)}
}
$g=@{A=$null;B=$null;Games=@();Screens=@();History=@();Undo=$null;Job=$null;Tracker=$null;Label='';Current='';Limit=60;Ready=$false;Series='A';Second=0;Demo=$false}
$timer=[Windows.Threading.DispatcherTimer]::new()
$timer.Interval=[timespan]::FromMilliseconds(250)
$win.Title=$v.Title.Text=Get-Text 'Game test' 'اختبار اللعب'
$v.Sub.Text=Get-Text 'One route. One change. Two runs.' 'نفس المسار. تغيير واحد. تجربتين.'
$v.PeakA.Content=Get-Text 'Slowest frame in A' 'أبطأ إطار في A'
$v.PeakB.Content=Get-Text 'Slowest frame in B' 'أبطأ إطار في B'
$v.Practice.Content=Get-Text 'Try example' 'جرّب المثال'
$v.Guide.Content=Get-Text 'Pictures' 'الصور'
$v.Done.Content=Get-Text 'Close' 'إغلاق'
$v.Step1.Text=Get-Text '1   Pick your game' '١   اختر لعبتك'
$v.GameHint.Text=Get-Text 'Start a match. Press Alt + Tab to return here, then click Refresh.' 'ادخل مباراة. اضغط Alt + Tab عشان ترجع لهالنافذة، ثم اضغط تحديث.'
$v.Refresh.Content=Get-Text 'Refresh' 'تحديث'
$v.MonitorLabel.Text=Get-Text 'Screen you play on' 'الشاشة اللي تلعب عليها'
$v.TargetLabel.Text=Get-Text 'Target FPS' 'هدف الإطارات'
$v.CapLabel.Text=Get-Text 'Game cap · 0 if unsure' 'حد اللعبة · صفر إذا ما تدري'
$v.OpenDisplay.Content=Get-Text 'Advanced display' 'العرض المتقدم'
$v.Step2.Text=Get-Text '2   Play the same route' '٢   العب نفس المسار'
$v.GoalLabel.Text=Get-Text 'Your goal and test time' 'هدفك ومدة الاختبار'
$v.NoteLabel.Text=Get-Text 'Optional note, e.g. Shadows high' 'ملاحظة اختيارية مثل الظلال عالية'
$v.NetLabel.Text=Get-Text 'Also ping router and Cloudflare (1.1.1.1)' 'افحص بنق الراوتر وكلاودفلير بعد (1.1.1.1)'
$v.DetailedLabel.Text=Get-Text 'Extra GPU timing (optional)' 'توقيت الكرت الإضافي (اختياري)'
$v.ChimeLabel.Text=Get-Text 'Play a sound when recording ends' 'نبّهني بصوت عند انتهاء التسجيل'
$v.CaptureHint.Text=Get-Text 'Switch back within 10 seconds of approval. Play until the timer ends. FPS appears here after the run.' 'بعد الموافقة ارجع للعبة خلال عشر ثواني. العب لين ينتهي الوقت. تظهر الإطارات هنا بعد التسجيل.'
$v.Folder.Content=Get-Text 'My recordings' 'تسجيلاتي'
$v.Reset.Content=Get-Text 'Start over' 'من جديد'
$v.Step3.Text=Get-Text '3   Compare the runs' '٣   قارن التجربتين'
$v.ProfileTitle.Text=Get-Text 'Keep my settings' 'احفظ إعداداتي'
$v.ProfileHelp.Text=Get-Text 'Save a local record for this game. Preview it below before loading. Changes here only fill this form. Set the actual options in your game.' 'احفظ نسخة محلية للعبة وراجعها تحت قبل التحميل. التغيير هنا يعبّي النموذج بس. عدّل الخيارات بنفسك داخل اللعبة.'
$v.Save.Content=Get-Text 'Save preset' 'احفظ الإعدادات'
$v.Load.Content=Get-Text 'Load preset' 'استرجع الإعدادات'
$v.Undo.Content=Get-Text 'Undo load' 'تراجع'
$v.ApplyA.Content=Get-Text 'Restore A fields' 'رجّع خانات أ'
$v.Status.Text=Get-Text 'First visit? Click Try example. No downloads or PC changes. For a real test, open the game and select it on the left.' 'أول مرة؟ اضغط جرّب المثال. بدون تحميل أو تغيير بالجهاز. للتجربة الحقيقية افتح اللعبة واخترها.'
[void]$v.Goal.Items.Add((Get-Text 'Smoothness' 'السلاسة'))
[void]$v.Goal.Items.Add((Get-Text 'Image quality' 'جودة الصورة'))
$v.Goal.SelectedIndex=0
[void]$v.Signal.Items.Add('CPU / GPU')
[void]$v.Signal.Items.Add((Get-Text 'Ping' 'البنق'))
[void]$v.Signal.Items.Add('VRAM')
[void]$v.Signal.Items.Add((Get-Text 'Disk activity' 'نشاط القرص'))
$v.Signal.SelectedIndex=0
[Windows.Automation.AutomationProperties]::SetName($v.Signal,(Get-Text 'Graph for the selected run' 'الرسم البياني للتجربة المحددة'))
$secondsList=@(30,60,120)
foreach ($duration in $secondsList) {[void]$v.Duration.Items.Add(("$duration "+(Get-Text 'sec' 'ثانية')))}
$v.Duration.SelectedIndex=1
foreach ($spec in 'Note:NoteLabel','Screen:MonitorLabel','Target:TargetLabel','Cap:CapLabel','Duration:GoalLabel','Goal:GoalLabel','Plans:ProfileTitle','GameList:Step1') {
    $k,$label=$spec.Split(':')
    [Windows.Automation.AutomationProperties]::SetName($v[$k],$v[$label].Text)
}
$v.Other.Content=Get-Text 'Other' 'أخرى'
$v.GeneratedLabel.Text=Get-Text 'Frame generation or Lossless Scaling is on' 'توليد الإطارات أو Lossless Scaling شغّال'
$v.AdviceLabel.Text=Get-Text 'Next setting to test' 'الإعداد اللي تجرّبه'
$v.SpeedName.Text=Get-Text 'Average FPS' 'متوسط الإطارات'
$v.LowName.Text=Get-Text '1% low' 'أبطأ ١٪'
$v.TailName.Text=Get-Text 'P99 frame time' 'زمن إطار P99'
$v.SpeedSub.Text=Get-Text 'Higher is better' 'الأعلى أفضل'
$v.LowSub.Text=Get-Text 'Higher is better' 'الأعلى أفضل'
$v.TailSub.Text=Get-Text 'Lower is better' 'الأقل أفضل'
$v.TailNumber.ToolTip=Get-Text '99% of frame times are at or below this value.' '٩٩٪ من أزمنة الإطارات تساوي هذا الرقم أو أقل.'
$v.Target.ToolTip=Get-Text 'Type your goal or use your monitor refresh rate.' 'اكتب هدفك أو استخدم تردد الشاشة.'
$v.Follow.ToolTip=Get-Text 'Copy the selected screen refresh rate into Target FPS. No display setting changes.' 'انسخ التردد لخانة الهدف بدون تغيير إعدادات الشاشة.'
$g.Family='Other'
$g.Picking=$false
function Update-Route {
    $profile=Get-TestRoute $g.Family
    foreach ($f in 'Cod','Rivals','Other') {
        $v[$f].Background=if ($f -eq $g.Family) {'#63E5C2'} else {'#23394A'}
        $v[$f].Foreground=if ($f -eq $g.Family) {'#0A2028'} else {'#DBE7F1'}
    }
    $v.RouteLabel.Text=$profile.Note+'  ·  '+(Get-Text 'optional' 'اختياري')
    $routeGame=if ($g.Family -eq 'Cod') {'Modern Warfare 4'} else {Get-MatchLabel $g.Family}
    $v.RouteKicker.Text=$routeGame+'     /     '+(Get-Text 'TEST PLAN' 'خطة الاختبار')
    $v.RouteName.Text=$profile.Title
    $v.Prep.Text=$profile.Prep
    $v.PathHint.Text=$profile.Play
    $shapeData=switch ($g.Family) {
        Cod {'M70 36 V48 M70 56 V68 M54 52 H66 M74 52 H86'}
        Rivals {'M73 34 L57 54 H69 L65 70 83 48 H71 Z'}
        default {'M51,53 H60 L65,40 72,64 78,52 H89'}
    }
    $v.Insignia.Data=[Windows.Media.Geometry]::Parse($shapeData)
}
function Set-Family([string]$Family,[bool]$Pick=$true) {
    if ($Family -notin 'Cod','Rivals','Other') { $Family='Other' }
    if ($g.A -and !$g.B -and $Family -ne $g.Family) { return }
    if ($Family -ne $g.Family -and !$g.Picking) {$v.Route.Clear(); $v.Note.Clear()}
    $g.Family=$Family
    Update-Route
    if ($Pick) {
        $g.Picking=$true
        try {
            $idx=Get-MintGameIndex $g.Games $Family
            $v.GameList.SelectedIndex=$idx
            if ($idx) {
                $v.Status.Text=Get-Text 'Confirm the selected process. Switch back to the game within 10 seconds of approval.' 'تأكد من العملية المختارة. ارجع للعبة خلال عشر ثواني بعد الموافقة.'
                if ($g.Games[$idx-1].ProcessName -eq 'cod') {
                    $v.Status.Text=Get-Text 'This name may be shared by several titles. Confirm MW4 is running in a match before recording.' 'اسم العملية مشترك بين أكثر من إصدار. تأكد إنك داخل مباراة MW4 قبل التسجيل.'
                }
            } else {
                $v.Status.Text=Get-Text 'Open your game, click Refresh and choose its window. Try example works without a game.' 'افتح اللعبة واضغط تحديث واختر نافذتها. المثال يشتغل بدون لعبة.'
            }
        } finally { $g.Picking=$false }
    }
    Update-ScreenInfo
}
function Show-TimingCards {
    $run=$g[$g.Series]
    if (!$run) {
        $v.SpeedNumber.Text=$v.LowNumber.Text=$v.TailNumber.Text='—'
        $v.Budget.Text=Get-Text 'Try example to see how to read these numbers.' 'اضغط جرّب المثال عشان تشوف معنى الأرقام.'
        return
    }
    $s=$run.Stats
    $v.SpeedNumber.Text=('{0:N1}' -f $s.Average)
    $v.LowNumber.Text=('{0:N1}' -f $s.Low)
    $v.TailNumber.Text=('{0:N2} ms' -f $s.P99Ms)
    $target=if ($run.Setup.Target) {[int]$run.Setup.Target} elseif (Test-Choices) {[int]$v.Target.Text} else {120}
    $out=$s.OverTwice($target)
    $line=Get-Text 'Run {0}   ·   {1} FPS target   ·   {2:N2} ms per frame   ·   {3} frames over {4:N2} ms (2×)' 'التجربة {0}  ·  الهدف {1} إطار  ·  {2:N2} ملّي ثانية للإطار  ·  {3} إطارات تجاوزت الضعف ({4:N2})'
    $v.Budget.Text=$line -f $g.Series,$target,(1000.0/$target),$out,(2000.0/$target)
    foreach ($pair in @(@('Speed','Average'),@('Low','Low'),@('Tail','P99Ms'))) {
        $field=$pair[1]
        $v[$pair[0]+'Sub'].Text=('{0}   ·   {1}' -f $g.Series,$(if ($field -eq 'P99Ms') {Get-Text 'Lower is better' 'الأقل أفضل'} else {Get-Text 'Higher is better' 'الأعلى أفضل'}))
    }
}

function Get-Games {
    $last=$null
    if ($v.GameList.SelectedIndex -gt 0) {$last=$g.Games[$v.GameList.SelectedIndex-1]}
    $g.Picking=$true
    $v.GameList.Items.Clear()
    [void]$v.GameList.Items.Add((Get-Text 'Choose a running game…' 'اختر اللعبة المفتوحة…'))
    if ($TestUI) { $g.Games=@([pscustomobject]@{ProcessName='Example';Id=75;MainWindowTitle='Test'},[pscustomobject]@{ProcessName='cod26-cod';Id=101},[pscustomobject]@{ProcessName='Marvel-Win64-Shipping';Id=102}) }
    else {
        $currentSession=[Diagnostics.Process]::GetCurrentProcess().SessionId
        $g.Games=@(Get-Process -ErrorAction SilentlyContinue | Where-Object {
            $_.Id -ne $PID -and $_.SessionId -eq $currentSession -and $_.MainWindowHandle -ne 0 -and
            ($_.MainWindowTitle -or (Get-GameFamily $_.ProcessName) -in 'Cod','Rivals') -and
            (Get-GameFamily $_.ProcessName) -ne 'Launcher' -and $_.ProcessName -notin 'ShellExperienceHost','TextInputHost','SearchHost','ApplicationFrameHost'
        } | Sort-Object ProcessName)
    }
    $index=0
    foreach ($p in $g.Games) {
        $i=$v.GameList.Items.Add(('PID {0}   ·   {1}' -f $p.Id,$p.ProcessName))
        if ($last -and $p.Id -eq $last.Id -and $p.ProcessName -eq $last.ProcessName) {$index=$i}
    }
    $v.GameList.SelectedIndex=$index
    $g.Picking=$false
    if (!$index -and $g.Family -ne 'Other') {Set-Family $g.Family $true}
    if (!$TestUI -and !$g.Games.Count) {$v.Status.Text=Get-Text 'Open your game and press Refresh. You can also import a PresentMon CSV.' 'افتح اللعبة واضغط تحديث. تقدر تستورد ملف من PresentMon بعد.'}
}
function Get-Screens {
    $oldScreen=$v.Screen.SelectedItem
    $v.Screen.Items.Clear()
    $g.Screens=@(foreach ($s in [Windows.Forms.Screen]::AllScreens) {
        $hertz=0
        try {$hertz=[Mint12.ScreenRate]::Get($s.DeviceName)} catch {}
        $hzLabel=if ($hertz) {"$hertz Hz"} else {'— Hz'}
        $name=$s.DeviceName -replace '^.*DISPLAY','Display '
        $txt=('{0}  ·  {1} × {2}  ·  {3}' -f $name,$s.Bounds.Width,$s.Bounds.Height,$hzLabel)
        [pscustomobject]@{Text=$txt;Hz=$hertz;Main=$s.Primary}
    })
    if ($TestUI) {
        $g.Screens=@([pscustomobject]@{Text='Display 1  ·  2560 × 1440  ·  240 Hz';Hz=240;Main=$true},
            [pscustomobject]@{Text='Display 2  ·  1920 × 1080  ·  60 Hz';Hz=60;Main=$false})
    }
    $selected=0
    foreach ($d in $g.Screens) {
        $i=$v.Screen.Items.Add($d.Text)
        if ($d.Main) {$selected=$i}
    }
    if (!$g.Screens.Count) {
        $g.Screens=@([pscustomobject]@{Text='—';Hz=0})
        [void]$v.Screen.Items.Add('—')
    }
    if ($oldScreen -and $v.Screen.Items.Contains($oldScreen)) { $v.Screen.SelectedItem=$oldScreen }
    else { $v.Screen.SelectedIndex=$selected }
}
function Get-Selections {
    $i=$v.GameList.SelectedIndex
    $title=if ($i -gt 0) {$g.Games[$i-1].ProcessName} elseif ($g.Current) {$g.Current} else {''}
    [pscustomobject]@{Game=$title;Family=$g.Family;Route=$v.Route.Text.Trim();Generated=[bool]$v.Generated.IsChecked;Target=[int]$v.Target.Text;Cap=[int]$v.Cap.Text;Screen=[string]$v.Screen.SelectedItem;Detailed=[bool]$v.Detailed.IsChecked;Network=[bool]$v.Network.IsChecked;Goal=$v.Goal.SelectedIndex;Note=$v.Note.Text.Trim();Length=$secondsList[$v.Duration.SelectedIndex]}
}
function Test-Choices {
    return ($v.Target.Text -match '^[0-9]{1,4}$' -and [int]$v.Target.Text -ge 1 -and [int]$v.Target.Text -le 1000 -and $v.Cap.Text -match '^[0-9]{1,4}$' -and [int]$v.Cap.Text -le 1000)
}
function Update-ScreenInfo {
    if (!$g.Ready) {return}
    if (!(Test-Choices)) { $v.DisplayHint.Text=Get-Text 'Enter a target from 1 to 1000. Use 0 for an unknown cap.' 'اكتب هدف من 1 إلى 1000. إذا ما تعرف الحد حط صفر.';return }
    $v.DisplayHint.Text=Get-MonitorAdvice $g.Screens[$v.Screen.SelectedIndex].Hz ([int]$v.Target.Text) ([int]$v.Cap.Text)
    $hz=$g.Screens[$v.Screen.SelectedIndex].Hz
    $v.Follow.Content=if ($hz -gt 1) {(Get-Text 'Use {0} Hz' 'استخدم {0} هرتز') -f $hz} else {'— Hz'}
    $v.Follow.IsEnabled=($hz -gt 1 -and $hz -le 1000 -and (!$g.A -or [bool]$g.B))
    $measured=$g[$g.Series]
    $kind=$g.Family
    if ($measured.Setup.Family) {$kind=$measured.Setup.Family}
    if ($g.Demo) {$measured=$null}
    if ($measured.Setup) {
        $plan=$measured.Setup
        $v.AdviceLabel.Text=((Get-Text 'Next setting to test after {0}' 'الإعداد اللي تجرّبه بعد {0}') -f $g.Series)
        $v.Advice.Text=Get-FrameAdvice $kind $measured $plan.Goal $plan.Target $plan.Cap $plan.Generated
    } else {
        $v.AdviceLabel.Text=Get-Text 'Next setting to test' 'الإعداد اللي تجرّبه'
        $v.Advice.Text=Get-FrameAdvice $kind $measured $v.Goal.SelectedIndex ([int]$v.Target.Text) ([int]$v.Cap.Text) ([bool]$v.Generated.IsChecked)
    }
    Show-TimingCards
}
function Show-History {
    $v.Plans.Items.Clear()
    $g.History=if ($TestUI) { @() } else { @(Read-GamePlans) }
    $g.History=@($g.History | Where-Object {$_})
    [void]$v.Plans.Items.Add((Get-Text 'Choose a saved preset…' 'اختر من الإعدادات المحفوظة…'))
    foreach ($item in $g.History) {
        [void]$v.Plans.Items.Add(($item.Setup.Game+'   /   '+$item.Saved+'   ·   '+$item.Setup.Note))
    }
    $v.Plans.SelectedIndex=0
}
function Set-PlanFields($Setup) {
    if ($v.Profiles.IsEnabled) {
        $kind=if ($Setup.Family) {$Setup.Family} else {Get-GameFamily $Setup.Game}
        Set-Family $kind $false
        $v.Route.Text=[string]$Setup.Route
        $v.Generated.IsChecked=($Setup.Generated -eq $true)
        $v.Target.Text=[string]$Setup.Target
    }
     $v.Cap.Text=[string]$Setup.Cap; $v.Goal.SelectedIndex=[int]$Setup.Goal
    $v.Note.Text=[string]$Setup.Note
    if ($v.Detailed.IsEnabled) { $v.Detailed.IsChecked=($Setup.Detailed -eq $true) }
    # Loading a saved plan never turns on internet probes. Only show this run's previous choice.
    if ($Setup.Network -and !$v.Network.IsChecked) { $v.Network.ToolTip=Get-Text 'Ping was on for this preset. Tick the box to enable it again.' 'البنق كان شغال. فعّله من الخانة إذا تبيه.' }
    else { $v.Network.ToolTip=$null }
    if ($v.Screen.Items.Contains($Setup.Screen)) { $v.Screen.SelectedItem=$Setup.Screen }
    if ($v.Duration.IsEnabled -and $secondsList -contains [int]$Setup.Length) { $v.Duration.SelectedIndex=[array]::IndexOf($secondsList,[int]$Setup.Length) }
    $g.Picking=$true
    $v.GameList.SelectedIndex=0
    # Imported presets can include .exe. Windows ProcessName omits it.
    # Still require exactly one match for this executable, even if a game hub is open.
    $savedName=[string]$Setup.Game
    if ((Get-GameFamily $savedName) -in 'Cod','Rivals') {
        $savedName=$savedName -replace '\.exe$',''
    }
    $eligible=@(for ($i=0;$i -lt $g.Games.Count;$i++) {
        if ($g.Games[$i].ProcessName -eq $savedName) {$i+1}
    })
    if ($eligible.Count -eq 1) {$v.GameList.SelectedIndex=$eligible[0]}
    $g.Picking=$false
    $g.Current=$Setup.Game
    Update-ScreenInfo
}
function Get-PlanText($Setup) {
    if (!$Setup) {return ''}
    $prefix=if ($Setup.Route) {$Setup.Route+'   /   '} else {''}
    if ($Setup.Generated) { $prefix+='FG   /   ' }
    return $prefix+('{0}   ·   {1} FPS   ·   {2} {3}   ·   {4}   {5}' -f $Setup.Game,$Setup.Target,(Get-Text 'Cap' 'الحد'),$Setup.Cap,$Setup.Screen,$Setup.Note)
}
function Format-Reading($Value,[string]$Unit) {
    if ($null -eq $Value -or $Value -lt 0) {return '—'}
    return ([string]$Value+$Unit)
}
function Draw-Readings {
    $run=$g[$g.Series]
    $plot=$v.Trace
    $plot.Children.Clear()
    if (!$run -or !$run.Samples.Count) { $v.TracePanel.Visibility='Collapsed';return }
    $v.TracePanel.Visibility='Visible'
    $mode=$v.Signal.SelectedIndex
    $fields=@('Cpu','Gpu'); $units='%';$top=100.0
    if ($mode -eq 1) {$fields=@('Local','Web'); $units='ms';$top=10.0}
    if ($mode -eq 2) {$fields=@('Vram');$units='MiB';$top=1.0}
    if ($mode -eq 3) {$fields=@('Disk');$units='MiB/s';$top=1.0}
    $colors=@('#63E5C2','#FFCF80')
    $labels=@{Cpu='CPU';Gpu='GPU';Local=(Get-Text 'Router' 'الراوتر');Web=(Get-Text 'Internet' 'الإنترنت');Vram='VRAM';Disk=(Get-Text 'Disk' 'القرص')}
    $valid=0
    foreach ($name in $fields) {
        foreach ($s in $run.Samples) {
            if ($null -ne $s.$name -and $s.$name -ge 0) {
                $valid++
                $top=[math]::Max($top,[double]$s.$name)
            }
        }
    }
    $v.KeyOne.Text=$labels[$fields[0]]
    $v.KeyTwo.Text=if ($fields.Count -gt 1) {$labels[$fields[1]]} else {''}
    $top=[math]::Ceiling($top)
    $v.TraceScale.Text=($g.Series+'    0–'+$top+' '+$units)
    $v.EmptyTrace.Visibility=if ($valid) {'Collapsed'} else {'Visible'}
    $v.EmptyTrace.Text=if ($mode -eq 1) {
        Get-Text 'No replies recorded. Enable ping before recording to compare your connection.' 'ما سجلنا ردود. فعّل فحص البنق قبل التسجيل عشان تقارن اتصالك.'
    } else { Get-Text 'No readings for this sensor.' 'ما توفرت قراءات لهذا القياس.' }
    $plot.Visibility=if ($valid) {'Visible'} else {'Collapsed'}
    if (!$valid -or $plot.ActualWidth -lt 1) {return}
    $step=$plot.ActualWidth/$run.Stats.Peaks.Count
    for ($k=0;$k -lt $fields.Count;$k++) {
        $name=$fields[$k]
        $prev=$null
        foreach ($s in $run.Samples) {
            if ($null -eq $s.$name -or $s.$name -lt 0) {$prev=$null;continue}
            $x=[math]::Max(1.5,[math]::Min([double]($s.At*$step),[double]($plot.ActualWidth-1.5)))
            $y=51-47*$s.$name/$top
            if ($prev -and $s.At-$prev.At -le 2.5) {
                $l=[Windows.Shapes.Line]::new()
                $l.X1=$px;$l.Y1=$py;$l.X2=$x;$l.Y2=$y
                $l.Stroke=$colors[$k];$l.StrokeThickness=1.6;$l.IsHitTestVisible=$false
                [void]$plot.Children.Add($l)
            }
            $dot=[Windows.Shapes.Ellipse]::new()
            $dot.Width=$dot.Height=3.5;$dot.Fill=$colors[$k]
            $dot.ToolTip=('{0} s   {1}   {2} {3}' -f $s.At,$labels[$name],$s.$name,$units)
            [Windows.Controls.Canvas]::SetLeft($dot,($x-1.75))
            [Windows.Controls.Canvas]::SetTop($dot,($y-1.75))
            [void]$plot.Children.Add($dot)
            $px=$x;$py=$y;$prev=$s
        }
    }
    $marker=[Windows.Shapes.Line]::new()
    $marker.X1=$marker.X2=($g.Second+0.5)*$step;$marker.Y2=55
    $marker.Stroke='White';$marker.StrokeDashArray='2 2';$marker.IsHitTestVisible=$false
    [void]$plot.Children.Add($marker)
}
function Show-Second([string]$Series,[int]$Index) {
    $run=$g[$Series]
    if (!$run) {return}
    $i=[math]::Max(0,[math]::Min([int]$Index,[int]($run.Stats.Peaks.Count-1)))
    $g.Series=$Series; $g.Second=$i
    $sample=Get-SampleAt $run $i
    $v.Focus.Text=('{0}   ·   {1:00} s   ·   {2:N1} ms   ·   GPU busy {3}' -f $Series,$i,$run.Stats.Peaks[$i],(Format-Reading ([math]::Round([double]$run.Stats.Busy[$i],1)) ' ms'))
    $v.Reading.Text=('CPU {0}    GPU {1}    VRAM {2}    Disk {3}    Router {4}    Web {5}' -f (Format-Reading $sample.Cpu '%'),(Format-Reading $sample.Gpu '%'),(Format-Reading $sample.Vram ' MiB'),(Format-Reading $sample.Disk ' MiB/s'),(Format-Reading $sample.Local ' ms'),(Format-Reading $sample.Web ' ms'))
    $v.Clue.Text=Get-PingHint $run $i
    if ($run.Source -eq 'Capture' -and !$run.Setup.Network) {
        $v.Clue.Text=Get-Text 'Ping was off for this run. Enable it before recording if you want to compare your connection.' 'فحص البنق كان مطفي. فعّله قبل التسجيل إذا تبي تقارن الاتصال.'
    }
    foreach ($id in 'A','B') {
        $canvas=$v['Graph'+$id]
        if ($canvas.Tag) {$canvas.Children.Remove($canvas.Tag);$canvas.Tag=$null}
        if ($Series -eq $id -and $canvas.ActualWidth -gt 0) {
            $tick=[Windows.Shapes.Line]::new()
            $tick.X1=$tick.X2=($i+0.5)*$canvas.ActualWidth/$run.Stats.Peaks.Count
            $tick.Y2=80;$tick.Stroke='White';$tick.StrokeDashArray='2 2';$tick.IsHitTestVisible=$false
            $canvas.Tag=$tick
            [void]$canvas.Children.Add($tick)
        }
    }
    Draw-Readings
    Update-ScreenInfo
}
function Draw-Charts {
    $maximum=30.0
    foreach ($side in 'A','B') {
        if ($g[$side]) { $maximum=[math]::Max($maximum,[double]$g[$side].Stats.Worst) }
    }
    foreach ($side in 'A','B') {
        $graph=$v['Graph'+$side]
        $graph.Children.Clear()
        if (!$g[$side] -or $graph.ActualWidth -lt 10) {continue}
        $stats=$g[$side].Stats
        $series=$stats.Peaks
        $unit=$graph.ActualWidth/$series.Count
        $base=if ($side -eq 'A') { '#FFCF80' } else {'#63E5C2'}
        for ($j=0;$j -lt $series.Count;$j++) {
            $bar=[Windows.Shapes.Rectangle]::new()
            $bar.Height=[math]::Max(1.0,[double](75*$series[$j]/$maximum))
            $bar.Width=[math]::Max(0.5,[double]($unit*0.86))
            $bar.Fill=if ($series[$j] -gt 25) {'#FF8F95'} else {$base}
            $bar.ToolTip=('{0}  ·  {1} s  ·  {2:N2} ms' -f $side,$j,$series[$j])
            [Windows.Controls.Canvas]::SetLeft($bar,[double]($j*$unit))
            [Windows.Controls.Canvas]::SetBottom($bar,0)
            [void]$graph.Children.Add($bar)
        }
        $guide=[Windows.Shapes.Line]::new()
        $guide.X2=$graph.ActualWidth
        $guide.Y1=$guide.Y2=80-75*25/$maximum
        $guide.Stroke='#9AAFC0';$guide.StrokeDashArray='3 3';$guide.IsHitTestVisible=$false
        [void]$graph.Children.Add($guide)
    }
    $v.Scale.Text=(Get-Text 'Click a bar for that second. Red = over 25 ms. Shared scale 0–{0:N0} ms.' 'اضغط على عمود لقراءة الثانية. الأحمر فوق 25 ملّي ثانية. المقياس المشترك من 0 إلى {0:N0}.') -f $maximum
}
function Paint-Game {
    $next=if ($g.A -and !$g.B) {'B'} else {'A'}
    $v.Capture.Content=(Get-Text 'Record {0}' 'سجّل {0}') -f $next
    $v.Import.Content=(Get-Text 'Import CSV {0}' 'استورد CSV {0}') -f $next
    $v.Undo.IsEnabled=[bool]$g.Undo
    $v.ApplyA.IsEnabled=($null -ne $g.A -and !$g.Demo)
    $v.Reset.IsEnabled=[bool]$g.A
    # Work is disabled during recording. Read the pair state rather than an inherited WPF IsEnabled.
    $editable=(!$g.A -or [bool]$g.B)
    foreach ($name in 'Profiles','Target','Route','Generated','Screen','Follow','Duration','Detailed','Network') { $v[$name].IsEnabled=$editable }
    $v.Load.IsEnabled=($v.Plans.SelectedIndex -gt 0 -and $editable)
    $v.Capture.IsEnabled=($editable -or $g.A.Source -ne 'File')
    $v.Import.IsEnabled=($editable -or $g.A.Source -ne 'Capture')
    $v.Save.IsEnabled=!$g.Demo
    $v.SharePicture.Visibility=if ($g.A -and $g.B) {'Visible'} else {'Collapsed'}
    $v.SharePicture.Content=if ($g.Demo) {Get-Text 'Save example PNG' 'احفظ صورة المثال'} else {Get-Text 'Save result PNG' 'احفظ صورة النتيجة'}
    $v.SharePicture.ToolTip=Get-Text 'Saves a picture on your PC. Leaves out paths, notes, process names and personal information. Nothing is sent.' 'يحفظ صورة بجهازك بدون المسارات والملاحظات وأسماء العمليات. ما يرسل شي.'
    if (!$g.A) {
        $v.SpeedSub.Text=$v.LowSub.Text=Get-Text 'Higher is better' 'الأعلى أفضل'
        $v.TailSub.Text=Get-Text 'Lower is better' 'الأقل أفضل'
    }
    Show-TimingCards
    $v.Badge.Text=if ($g.Demo) { Get-Text 'EXAMPLE ONLY' 'مثال فقط' } elseif (!$g.A) {''} elseif ($g[$g.Series].Source -eq 'File') {'CSV'} else {'PresentMon'}
    foreach ($side in 'A','B') {
        $run=$g[$side]
        $v[$side+'row'].Visibility=if ($run) {'Visible'} else {'Collapsed'}
        $v['Peak'+$side].Visibility=$v[$side+'row'].Visibility
        if (!$run) {continue}
        $s=$run.Stats
        $v['Summary'+$side].Text=('{0}   {1}   ·   {2:N1} s   ·   {3:N1} FPS   ·   1% low {4:N1}   ·   {5} >25 ms' -f $side,$s.App,$s.Seconds,$s.Average,$s.Low,$s.Spikes)
        if ($run.Setup.Note) { $v['Summary'+$side].Text+='   ·   '+$run.Setup.Note }
    }
    if (!$g.A) {
        $v.Lead.Text=Get-Text 'Select your game and click Record A. FPS appears here after the timer ends.' 'اختر لعبتك واضغط سجّل A. تظهر الإطارات هنا بعد انتهاء المؤقّت.'
        $v.Focus.Text=Get-Text 'A = before. B = after.' 'A قبل التعديل. B بعد التعديل.'
        $v.Reading.Text=''
        $v.Reading.Visibility='Collapsed'
        $v.Scale.Visibility='Collapsed'
        $v.Clue.Text=Get-Text 'Warm up first. Change just one setting between runs. Keep the route and test length the same.' 'شغّل اللعبة شوي. غيّر خيار واحد بس بين التجربتين وكرّر نفس المسار والمدة.'
        $v.Scale.Text=''
        $v.TracePanel.Visibility='Collapsed'
        $v.Trace.Children.Clear()
        $v.Explain.Text=Get-Text 'The example uses made-up frames. Real captures use the official PresentMon helper. Import CSV also works without the helper.' 'المثال بأرقام للتجربة. التسجيل الفعلي يحتاج أداة PresentMon الرسمية. استيراد ملف CSV يشتغل بدونها.'
    } else {
        $v.Reading.Visibility='Visible'
        $v.Scale.Visibility='Visible'
        $v.Lead.Text=Get-DeltaNote $g.A $g.B
        Draw-Charts
        Show-Second $g.Series $g.Second
        $v.Explain.Text=Get-Text 'Higher 1% low means the slowest frames ran faster. A dash is missing data. Sensors are approximate. Router and web are separate from game ping.' 'ارتفاع أداء أبطأ 1 بالمية يعني الإطارات البطيئة صارت أسرع. الشرطة تعني قراءة غير متاحة. القياسات تقريبية وبنق اللعبة يختلف.'
    }
    Update-ScreenInfo
}

function Use-Run($Run,$Plan) {
    if ($Run.Source -eq 'File' -and $Run.RecordedSetup) { $Plan=$Run.RecordedSetup }
    if (($Run.Source -eq 'Capture' -or $Run.RecordedSetup) -and (Test-IncompleteRun $Run.Stats $Plan)) {
        $v.Status.Text=Get-Text 'Incomplete recording. Choose a full run or record this step again. Keep playing until the timer ends.' 'التسجيل ناقص. اختر تسجيل كامل أو أعد هالخطوة. خلك داخل اللعبة لين ينتهي الوقت.'
        return
    }
    if ($Run.Source -eq 'File' -and (Get-GameFamily $Run.Stats.App) -eq 'Launcher') {
        $v.Status.Text=Get-Text 'The main stream in this file is a launcher or utility. Choose a recording of the game itself.' 'الملف هذا للمشغّل أو أداة ثانية. اختَر تسجيل اللعبة نفسها.'
        return
    }
    if ($g.Demo -or $g.B) { $g.A=$null; $g.B=$null }
    $g.Demo=$false
    if ($Run.Source -eq 'File') {
        $detected=Get-GameFamily $Run.Stats.App
        if ($detected -in 'Cod','Rivals' -or !$Run.RecordedSetup) { $Plan.Family=$detected }
        $Plan.Game=$Run.Stats.App
        if (!$g.A) { Set-PlanFields $Plan }
        $v.GameList.SelectedIndex=0
    }
    if ($Run.Source -ne 'Demo') {
        if ($g.A) {
            $Run | Add-Member Setup $Plan
            $issue=Get-PairIssue $g.A $Run
            if ($issue) { $v.Status.Text=$issue; return }
        }
    }
    $g.Current=$Plan.Game
    if (!$Run.Setup) {$Run | Add-Member Setup $Plan}
    $g.Series=if ($g.A) {'B'} else {'A'}
    $g[$g.Series]=$Run
    $g.Second=$Run.Stats.PeakSecond
    Paint-Game
    $v.ScoreScroll.ScrollToHome()
    $v.Status.Text=(Get-Text '{0:N0} frames read. Showing the busiest stream of {1}. Invalid rows skipped: {2}. Click a bar for details.' 'قرأنا {0:N0} إطار. نعرض أكثر مسار فيه إطارات من {1}. تجاهلنا {2} قراءة غير صالحة. اضغط على عمود للتفاصيل.') -f $Run.Stats.Count,$Run.Stats.Streams,$Run.Stats.Skipped
    if ($Run.DetailsUnavailable) {
        $v.Status.Text=Get-Text 'Frames saved. Sensor data and settings could not be saved. Check your recordings folder and free space.' 'حفظنا الإطارات، لكن ما قدرنا نحفظ القراءات والإعدادات. راجع مجلد التسجيلات والمساحة.'
    } elseif ($Run.Source -eq 'File' -and !$Run.RecordedSetup) {
        $v.Status.Text=Get-Text 'CSV only. No matching saved settings. Check the game, target and route. Click a bar for details.' 'ملف CSV بدون إعدادات مطابقة. تأكد من اللعبة والهدف والمسار واضغط على عمود للتفاصيل.'
    }
}
function Show-CaptureError([string]$Message) {
    $v.Status.Text=switch -Regex ($Message) {
        'WrongHash' {Get-Text 'PresentMon verification failed. Nothing was launched. Use Import CSV or check the official release.' 'فشل التحقق من الأداة وما اشتغلت. استورد CSV أو راجع الإصدار الرسمي.';break}
        'BadTarget' {Get-Text 'The game closed or switched processes. Enter a match, press Refresh and select it again.' 'اللعبة تسكّرت أو تغيّرت عمليتها. ادخل مباراة واضغط تحديث واخترها مرة ثانية.';break}
        'HelperExit' {Get-Text 'PresentMon stopped with an error. Try again with Extra GPU timing off. Leave security on. You can also use the game FPS counter.' 'توقّف PresentMon بخطأ. جرّب بدون توقيت الكرت الإضافي. خلّ الحماية شغّالة أو استخدم عداد اللعبة.';break}
        'NoOutput' {Get-Text 'No recording file was created. Open My recordings and check free space. You can use the in-game counter instead.' 'ما وصلنا ملف تسجيل. افتح تسجيلاتي وشيّك على المساحة. تقدر تستخدم عدّاد اللعبة.';break}
        'NoMatch' {Get-Text 'No frames matched the selected process. Enter a match, press Refresh and reselect the game. Leave protection on.' 'ما لقينا إطارات للعملية المختارة. ادخل مباراة واضغط تحديث واختر اللعبة من جديد. خلّ الحماية شغّالة.';break}
        'TooFewFrames' {Get-Text 'Under 30 usable frames. Enter a playable scene before recording. Switch back within 10 seconds and keep playing.' 'وصلنا أقل من ٣٠ إطار. ادخل اللعب قبل التسجيل وارجع للعبة خلال ١٠ ثواني وواصل اللعب.';break}
        'RecorderResult' {Get-Text 'No usable result came back. Reopen Game test from the extracted folder and try again.' 'ما وصلتنا نتيجة صالحة. افتح نسخة جديدة من المجلد المستخرج وجرّب مرة ثانية.';break}
        'NoFrames' {Get-Text 'No usable frames. Refresh inside a match, check the game process and leave Extra GPU timing off. For a manual comparison, open Higher FPS settings. Keep protection on.' 'ما وصلتنا إطارات صالحة. ادخل مباراة واضغط تحديث واختر اللعبة وطفّ توقيت الكرت الإضافي. للمقارنة اليدوية اختر إعدادات لرفع الإطارات وخلّ الحماية شغّالة.';break}
        'NoHelper|Download|Need64' {Get-Text 'Could not get PresentMon for Windows x64. Check your connection or import a local PresentMon CSV.' 'ما قدرنا نحمل أداة ويندوز x64. تأكد من الاتصال أو استورد ملف CSV محلي.';break}
        'Launch' {Get-Text 'Recording did not start. Windows approval may have been cancelled. You can use Import CSV.' 'ما بدأ التسجيل. يمكن ألغيت موافقة ويندوز. تقدر تستورد CSV.';break}
        'LargeCSV' {Get-Text 'Choose a shorter run. Limit 10 minutes, 64 MiB and 250,000 rows.' 'اختر ملف أقصر. الحد عشر دقايق و64 ميجابايت و250 ألف سطر.';break}
        'Header' {Get-Text 'Choose a local PresentMon CSV with FrameTime or MsBetweenPresents, in milliseconds.' 'اختر ملف CSV محلي من PresentMon فيه FrameTime أو MsBetweenPresents بالملّي ثانية.';break}
        'CaptureTimeout' {Get-Text 'The recorder took too long. Check PresentMon before retrying. No result was assumed.' 'تأخرت أداة التسجيل. تأكد إنها وقفت قبل المحاولة من جديد.';break}
        default {(Get-Text 'Could not finish. Previous results are kept. ' 'تعذّر الإكمال. حافظنا على النتايج السابقة. ')+$Message}
    }
}
function Set-Recording([bool]$Busy) {
    $v.SharePicture.IsEnabled=!$Busy
    $v.Work.IsEnabled=!$Busy; $v.Done.IsEnabled=!$Busy; $v.Practice.IsEnabled=!$Busy
    $v.Bar.IsIndeterminate=$Busy
    if (!$Busy) { $timer.Stop(); $v.Bar.Value=0 }
}
function Dispose-Recording {
    $handle=$g.Job
    $g.Job=$null
    Close-MintRecorder $handle
    Set-Recording $false
}
function Start-GameWorker($Plan,$Request) {
    $g.Plan=$Plan
    $g.Tracker=[hashtable]::Synchronized(@{Phase='Init';Start=$null})
    try {
        Set-Recording $true
        $g.Job=Start-MintRecorder $Request $g.Tracker $Language
        $timer.Start()
    } catch { $why=$_.Exception.GetBaseException().Message; Dispose-Recording;Show-CaptureError $why }
}
function Start-Recording {
    if ($TestUI -or $g.Job) {return}
    if ($v.GameList.SelectedIndex -lt 1) { $v.Status.Text=Get-Text 'Open your game first. Press Refresh and choose it in step 1.' 'افتح لعبتك أول. اضغط تحديث واخترها بالخطوة الأولى.'; return }
    if (!(Test-Choices)) { $v.Status.Text=$v.DisplayHint.Text;return }
    $targetGame=$g.Games[$v.GameList.SelectedIndex-1]
    $plan=Get-Selections
    $kind=Get-GameFamily $plan.Game
    if ($kind -eq 'Launcher' -or $kind -ne $plan.Family) {
        $v.Status.Text=Get-Text 'Choose the actual game window and matching profile. Skip its launcher.' 'اختر اللعبة نفسها وملفها الصحيح وتخطّ المشغّل.'
        return
    }
    if ($g.A -and !$g.B -and $g.A.Setup.Screen -ne $plan.Screen) {
        $v.Status.Text=Get-Text 'Your display changed. Choose Start over and record both runs on the same display.' 'تغيّرت الشاشة. اضغط من جديد وسجّل التجربتين على نفس الشاشة.'
        return
    }
    if ($g.A -and !$g.B -and $g.A.Source -eq 'File') {
        $v.Status.Text=Get-Text 'Use Import CSV B for this pair, or press Start over for live recording.' 'استورد ملف B للمقارنة أو اضغط من جديد للتسجيل الفعلي.'
        return
    }
    if ($g.A -and !$g.B -and $g.A.Setup.Game -ne $plan.Game) {
        $v.Status.Text=Get-Text 'Select the same game for B or click Start over to switch games.' 'اختر نفس اللعبة في B أو اضغط من جديد عشان تغيّر اللعبة.';return
    }
    $msg=Get-Text 'Record {0} for {1} seconds? On first use, the app downloads PresentMon 2.6.1 x64 from its official GitHub release and verifies the file. Windows may ask for permission to run PresentMon. Only performance data is saved locally, not video. After approval switch to the game within 10 seconds.' 'نسجّل أداء {0} لمدة {1} ثانية؟ أول مرة نحمّل PresentMon 2.6.1 x64 من إصداره الرسمي على جيت هب ونتحقق من الملف. ممكن يطلب ويندوز موافقتك لتشغيل الأداة. نحفظ قياسات محلية بدون فيديو. بعد الموافقة ارجع للعبة خلال عشر ثواني.'
    $msg=$msg -f ($plan.Game+' / PID '+$targetGame.Id),$plan.Length
    if ($g.B -and !$g.Demo) { $msg+=[Environment]::NewLine+(Get-Text 'A new pair will replace this comparison on screen. Saved files stay on your PC.' 'التجربة الجديدة بتستبدل المقارنة على الشاشة. الملفات المحفوظة تبقى بجهازك.') }
    if ([Windows.MessageBox]::Show($win,$msg,$win.Title,'YesNo','Question','No') -ne 'Yes') {return}
    $req=@{Plan=$plan;GameId=$targetGame.Id;Name=$targetGame.ProcessName;Length=$plan.Length;Ping=[bool]$v.Network.IsChecked;Detailed=[bool]$v.Detailed.IsChecked}
    Start-GameWorker $plan $req
}
$timer.Add_Tick({
    if (!$g.Job) {return}
    if (!$g.Job.Task.IsCompleted) {
        $v.Status.Text=switch ($g.Tracker.Phase) {
            Init {Get-Text 'Starting the recorder…' 'نشغّل المسجّل…'}
            Check {Get-Text 'Checking the selected game…' 'نتأكّد من اللعبة المختارة…'}
            Get {Get-Text 'Preparing and verifying PresentMon. First use needs internet.' 'نجهز الأداة ونتحقق منها. أول مرة تحتاج إنترنت.'}
            Launch {Get-Text 'Look for the Windows permission prompt for PresentMon.' 'راجع طلب الموافقة من ويندوز لأداة PresentMon.'}
            Read {Get-Text 'Reading the recorded frames…' 'نقرأ الإطارات المسجّلة…'}
            Run {
                $elapsed=([datetime]::UtcNow-$g.Tracker.Start).TotalSeconds-10
                $left=[math]::Max(0.0,[math]::Ceiling($g.Plan.Length-$elapsed))
                $v.Bar.IsIndeterminate=$false
                $v.Bar.Value=[math]::Min(100.0,[math]::Max(0.0,(100*$elapsed/$g.Plan.Length)))
                if ($elapsed -lt 0) {(Get-Text 'Switch to your game now. Starts in {0} s.' 'ارجع للعبة الحين. البداية خلال {0} ثانية.') -f [math]::Ceiling(-$elapsed)}
                elseif ($left -gt 0) {(Get-Text 'Play now · about {0} s left. Use Alt + Tab to return when done.' 'العب الحين · باقي تقريبًا {0} ثانية. ارجع بـ Alt + Tab بعد ما تخلص.') -f $left}
                else {Get-Text 'Finishing the capture…' 'ننهي التسجيل…'}
            }
        }
        return
    }
    try {
        $recorded=Receive-MintRecorder $g.Job
        Set-Recording $false
        Use-Run $recorded $g.Plan
    } catch { Show-CaptureError $_.Exception.GetBaseException().Message }
    finally {
        Dispose-Recording
        if ($v.Chime.IsChecked) {try {[System.Media.SystemSounds]::Asterisk.Play()} catch {}}
    }
})
$v.SharePicture.Add_Click({
    if ($TestUI -or $g.Job -or !$g.A -or !$g.B) {return}
    try {
        $dialog=[Microsoft.Win32.SaveFileDialog]::new()
        $dialog.Filter='PNG  |*.png';$dialog.DefaultExt='.png';$dialog.AddExtension=$true
        $dialog.Title=Get-Text 'Save a new result picture on this PC' 'احفظ صورة جديدة للنتيجة على جهازك'
        $tag=if ($g.Demo) {'Example'} else {'Game-Test'}
        $dialog.FileName='Game-test-'+$tag+'-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'.png'
        $dialog.OverwritePrompt=$false
        if ($dialog.ShowDialog($win) -ne $true) {return}
        if ([IO.File]::Exists($dialog.FileName)) {
            $v.Status.Text=Get-Text 'This name is taken. Choose a new name to keep both pictures.' 'الاسم مستخدم. اختَر اسم جديد عشان تحتفظ بالصورتين.'
            return
        }
        $target=if (Test-Choices) {[int]$v.Target.Text} else {120}
        $card=New-GamePicture $g.A $g.B $g.Family $target
        Save-GamePicture $card $dialog.FileName
        $v.Status.Text=(Get-Text 'Picture saved here. Nothing sent.  ' 'حفظنا الصورة هنا وما أرسلنا شي.  ')+$dialog.FileName
    } catch {
        $v.Status.Text=Get-Text 'Could not save. Use a new PNG name in a local folder and check free space.' 'تعذّر الحفظ. اختر اسم PNG جديد بمجلد محلي وتأكد من المساحة.'
    }
})
# Display recommendations and optional typed averages never touch a game or a captured score.
$v.FpsOpen.Content=$v.FpsTitle.Text=Get-Text 'Higher FPS settings' 'إعدادات لرفع الإطارات'
$v.FpsBack.Content=Get-Text 'Back to game test' 'ارجع للاختبار'
$v.FpsIntro.Text=Get-Text 'Change one option yourself in the game. The app does not read or change your graphics settings.' 'غيّر خيار واحد بنفسك داخل اللعبة. البرنامج ما يقرأ إعدادات الرسوم ولا يغيّرها.'
$v.FpsChooseGame.Text=Get-Text '1   Choose your game' '١   اختَر لعبتك'
$v.FpsChooseRes.Text=Get-Text '2   Match the resolution in your game' '٢   اختَر دقة العرض الموجودة في اللعبة'
$v.FpsOutput.Text=Get-Text 'Output resolution' 'دقة العرض'
$v.FpsListTitle.Text=Get-Text 'Settings to try in order' 'جرّب الإعدادات بالترتيب'
$v.FpsListHint.Text=Get-Text 'Note your original values. Skip options your game or graphics card does not show.' 'احفظ القيم الأصلية. تخطّ أي خيار ما يظهر عندك حسب اللعبة أو الكرت.'
$v.FpsStart.Text=Get-Text 'Try this first' 'ابدأ بهالخطوة'
$v.FpsCheck.Text=Get-Text 'Check the FPS limit. For base FPS, turn frame generation off in A and B. Repeat the same route. Undo if clarity or smoothness suffers.' 'راجع حد إطارات اللعب أول. لقياس الأداء الأساسي طفّ توليد الإطارات في التجربتين. كرّر نفس المسار ورجّع الإعداد إذا قلّ الوضوح أو السلاسة.'
$v.ManualTitle.Text=Get-Text 'No recording? Compare by hand' 'ما قدرت تسجّل؟ قارن يدويًا'
$v.ManualLabelA.Text=Get-Text 'A  ·  Before (FPS)' 'A  ·  قبل (FPS)'
$v.ManualLabelB.Text=Get-Text 'B  ·  After (FPS)' 'B  ·  بعد (FPS)'
$v.ManualNotice.Text=Get-Text 'Manual estimate only. These values stay in this window and never affect recorded scores.' 'تقدير يدوي هنا بس. ما يدخل في التسجيلات أو النتائج المحفوظة.'
foreach ($letter in 'A','B') {
    [Windows.Automation.AutomationProperties]::SetName($v['Manual'+$letter],$v['ManualLabel'+$letter].Text)
}
$fps=@{Catalog=$null;Profile='Cod';Index=0;Display='';Context='';Entries=@{};Switching=$false}
function Update-ManualScore {
    if ($fps.Switching -or !$fps.Context) {return}
    $fps.Entries[$fps.Context]=@($v.ManualA.Text,$v.ManualB.Text)
    $v.ManualResult.Text=Get-ManualFpsChange $v.ManualA.Text $v.ManualB.Text
}
function Update-FpsGuide {
    $family=$fps.Profile
    $game=$fps.Catalog.$family
    $rec=$game.options[$fps.Index]
    $v.FpsGameName.Text=$game.title
    $v.FpsMenu.Text=$game.menu
    $v.FpsPath.Text=$game.path.$Language
    $v.FpsPixels.Text=$rec.size
    $v.FpsFirst.Text=$rec.first.$Language
    $v.ManualTip.Text=$game.fallback.$Language
    $v.FpsList.ItemsSource=@(foreach ($row in $rec.rows) {
        $value=$row.value
        if ($value -eq '1 step lower' -and $Language -eq 'ar') {$value='أقل بدرجة'}
        [pscustomobject]@{Option=$row.label;Mode=$value;Why=$row.note.$Language}
    })
    foreach ($item in 'PickCod','PickRivals','Pick1080','Pick1440','Pick2160') {
        $b=$v[$item]
        $active=($b.Tag -eq $family -or $b.Tag -eq [string]$fps.Index)
        $b.Background=if ($active) {'#63E5C2'} else {'#213747'}
        $b.Foreground=if ($active) {'#0A2028'} else {'#DBE7F1'}
        $note=if ($active) {Get-Text 'Selected' 'محدّد'} else {''}
        [Windows.Automation.AutomationProperties]::SetItemStatus($b,$note)
    }
    $fps.Switching=$true
    try {
        $fps.Context=$family+'-'+$fps.Index
        $values=$fps.Entries[$fps.Context]
        if (!$values) {$values=@('','')}
        $v.ManualA.Text=$values[0]
        $v.ManualB.Text=$values[1]
    } finally { $fps.Switching=$false }
    Update-ManualScore
}
function Close-FpsGuide {
    $v.FpsPage.Visibility='Collapsed'
    foreach ($name in 'GameHeader','Work','GameFoot') {$v[$name].Visibility='Visible'}
    [void]$v.FpsOpen.Focus()
}
$v.ManualA.Add_TextChanged({Update-ManualScore})
$v.ManualB.Add_TextChanged({Update-ManualScore})
$v.FpsOpen.Add_Click({
    if ($g.Job) {return}
    try {
        if (!$fps.Catalog) { $fps.Catalog=Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot 'FpsGuide.json') | ConvertFrom-Json }
        if ($g.Family -in 'Cod','Rivals') {$fps.Profile=$g.Family}
        if ($fps.Display -ne [string]$v.Screen.SelectedItem) {
            $fps.Display=[string]$v.Screen.SelectedItem
            $fps.Index=Get-GuidanceResolution $fps.Display
        }
        Update-FpsGuide
        foreach ($name in 'GameHeader','Work','GameFoot') {$v[$name].Visibility='Hidden'}
        $v.FpsPage.Visibility='Visible'
        $v.FpsScroll.ScrollToHome()
        [void]$v.FpsBack.Focus()
    } catch {
        Close-FpsGuide
        $v.Status.Text=Get-Text 'Could not open settings. Open Pictures for the offline guide.' 'ما قدرنا نعرض الإعدادات. افتح الصور للدليل المحلي.'
    }
})
foreach ($item in 'PickCod','PickRivals','Pick1080','Pick1440','Pick2160') {
    $v[$item].Add_Click({
        param($sender,$ev)
        if ($sender.Tag -in 'Cod','Rivals') {$fps.Profile=$sender.Tag}
        else {$fps.Index=[int]$sender.Tag}
        Update-FpsGuide
    })
}
$v.FpsBack.Add_Click({Close-FpsGuide})
$win.Add_PreviewKeyDown({
    param($sender,$ev)
    if ($ev.Key -eq 'Escape' -and $v.FpsPage.IsVisible) {
        $ev.Handled=$true
        Close-FpsGuide
    }
})

$v.Practice.Add_Click({
    if ($g.A -and !$g.Demo -and [Windows.MessageBox]::Show($win,(Get-Text 'Replace the displayed results with an example? Files stay on this PC.' 'نعرض المثال بدل النتايج الحالية؟ الملفات تبقى بجهازك.'),$win.Title,'YesNo','Question','No') -ne 'Yes') {return}
    $g.A=Get-MintExample $false; $g.B=Get-MintExample $true; $g.Series='A'; $g.Demo=$true
    $g.Second=$g.A.Stats.PeakSecond
    Paint-Game
    $v.Status.Text=Get-Text 'Example only. Compare the red spikes. To try it yourself, open your game, press Refresh and choose Record A.' 'هذا مثال فقط. قارن الأعمدة الحمراء. للتجربة افتح لعبتك واضغط تحديث ثم سجّل A.'
})
$v.Refresh.Add_Click({Get-Games;Get-Screens;Update-ScreenInfo})
$v.Follow.Add_Click({
    $hz=$g.Screens[$v.Screen.SelectedIndex].Hz
    if ($hz -gt 1 -and $hz -le 1000) {$v.Target.Text=[string]$hz}
})
$v.Generated.Add_Click({ Update-ScreenInfo })
foreach ($name in 'Cod','Rivals','Other') {
    $v[$name].Add_Click({param($sender,$evt)
        if ($g.B -and !$g.Demo -and $sender.Name -ne $g.Family) {
            $v.Status.Text=Get-Text 'Choose Start over before changing games. Saved results stay on this PC.' 'اضغط من جديد قبل تغيير اللعبة. تظل النتائج محفوظة بالجهاز.'
            return
        }
        Set-Family $sender.Name $true
    })
}
$v.GameList.Add_SelectionChanged({
    if (!$g.Ready -or $g.Picking -or $v.GameList.SelectedIndex -lt 1) {return}
    $family=Get-GameFamily $g.Games[$v.GameList.SelectedIndex-1].ProcessName
    if ($family -eq 'Launcher') {
        $v.GameList.SelectedIndex=0
        $v.Status.Text=Get-Text 'That is a launcher or utility. Open the actual game and press Refresh.' 'هذا مشغّل أو أداة. افتح اللعبة نفسها واضغط تحديث.'
    } elseif ($family -in 'Cod','Rivals','Other') {
        if ($g.A -and !$g.Demo -and $family -ne $g.Family) {
            $v.GameList.SelectedIndex=0
            $v.Status.Text=Get-Text 'Choose Start over before switching games.' 'اضغط من جديد قبل تغيير اللعبة.'
        } else { Set-Family $family $false }
    }
})
$v.Capture.Add_Click({Start-Recording})
$v.Import.Add_Click({
    if ($TestUI) {return}
    if (!(Test-Choices)) {$v.Status.Text=$v.DisplayHint.Text;return}
    if ($g.A -and !$g.B -and $g.A.Source -eq 'Capture') {
        $v.Status.Text=Get-Text 'Record B for this pair, or press Start over to compare two files.' 'سجّل B لهالمقارنة أو اضغط من جديد عشان تقارن ملفين.'
        return
    }
    $picker=[Microsoft.Win32.OpenFileDialog]::new()
    $picker.Filter='PresentMon CSV (*.csv)|*.csv'
    $picker.Multiselect=$false
    if ($picker.ShowDialog($win)) {
        try {
            $fileRun=Import-FrameRun $picker.FileName
            $newPlan=Get-Selections
            if ($g.A -and !$g.B -and (Test-SameRecording $g.A $fileRun)) {
                $v.Status.Text=Get-Text 'Choose a different CSV for B. You already used this file for A.' 'اختر ملف ثاني للتجربة B. هذا نفس ملف A.'
                return
            }
            Use-Run $fileRun $newPlan
        } catch {Show-CaptureError $_.Exception.GetBaseException().Message}
    }
})
$v.Reset.Add_Click({
    $g.A=$null;$g.B=$null;$g.Current='';$g.Undo=$null;$g.Demo=$false;$g.Series='A';$g.Second=0
    Paint-Game
    $v.Status.Text=Get-Text 'Ready for A. Recordings and saved presets are unchanged.' 'جاهز للتجربة A. التسجيلات والإعدادات المحفوظة ما تغيّرت.'
})
$v.Save.Add_Click({
    if ($TestUI) {return}
    if (!(Test-Choices)) {$v.Status.Text=$v.DisplayHint.Text;return}
    $snapshot=Get-Selections
    if (!$snapshot.Game) { $v.Status.Text=Get-Text 'Choose a game or import a game CSV first.' 'اختر لعبة أو استورد ملف اللعبة أول.'; return }
    try {
        $matched=$g[$g.Series]
        if ($matched -and !(Test-PlanMatch $matched.Setup $snapshot)) { $matched=$null }
        $saved=Save-GamePlan $snapshot $matched
        Show-History
        $v.Plans.SelectedIndex=1
        $v.Status.Text=Get-Text 'Saved on this PC. Scores appear only for matching settings. Use Load preset to fill this form.' 'حفظناها محليًا. الأرقام تظهر للإعدادات المطابقة فقط. اضغط استرجع الإعدادات لتعبئة النموذج.'
        $v.Status.ToolTip=$saved
    } catch {$v.Status.Text=Get-Text 'Could not save. Check your local profile folder.' 'تعذّر الحفظ. راجع مجلد المستخدم.'}
})
$v.Plans.Add_SelectionChanged({
    $v.Load.IsEnabled=($v.Plans.SelectedIndex -gt 0 -and $v.Profiles.IsEnabled)
    $v.Preview.Text=''
    if ($v.Load.IsEnabled) {
        $item=$g.History[$v.Plans.SelectedIndex-1]
        $v.Preview.Text=Get-PlanText $item.Setup
        if ($item.Score) {$v.Preview.Text+='   /   '+$item.Score.Fps+' FPS   ·   1% '+$item.Score.Low}
    }
})
$v.Load.Add_Click({
    if (!(Test-Choices)) {$v.Status.Text=$v.DisplayHint.Text;return}
    $g.Undo=Get-Selections
    Set-PlanFields $g.History[$v.Plans.SelectedIndex-1].Setup
    $v.Undo.IsEnabled=$true
    $v.Status.Text=Get-Text 'Preset loaded into this form. Check the selected monitor. Match the settings in your game manually.' 'استرجعنا الإعدادات بالنموذج. تأكّد من الشاشة وطبّق الخيارات في اللعبة بنفسك.'
})
$v.ApplyA.Add_Click({
    if (!(Test-Choices)) {$v.Status.Text=$v.DisplayHint.Text;return}
    $g.Undo=Get-Selections; Set-PlanFields $g.A.Setup; $v.Undo.IsEnabled=$true
    $v.Status.Text=Get-Text 'A settings restored on this form. Change the settings inside your game yourself.' 'رجعنا إعدادات A في النموذج. عدّل اللعبة بنفسك.'
})
$v.Undo.Add_Click({ if ($g.Undo) {Set-PlanFields $g.Undo;$g.Undo=$null;$v.Undo.IsEnabled=$false} })
$v.Folder.Add_Click({
    if (!$TestUI) {
        try { $root=Get-MintFolder 'Runs'; Start-Process -FilePath (Join-Path ([Environment]::GetFolderPath('Windows')) 'explorer.exe') -ArgumentList ('"'+$root+'"') -ErrorAction Stop }
        catch { $v.Status.Text='%LOCALAPPDATA%\SalmanIT\Runs' }
    }
})
$v.Guide.Add_Click({
    if (!$TestUI) {
        try {Start-Process -FilePath (Join-Path (Split-Path $PSScriptRoot -Parent) 'docs/First-Test.html') -ErrorAction Stop}
        catch {$v.Status.Text='docs\First-Test.html'}
    }
})
$v.OpenDisplay.Add_Click({if (!$TestUI) {try {Start-Process 'ms-settings:display-advanced' -ErrorAction Stop} catch {$v.Status.Text='Settings / System / Display'}}})
$v.Target.Add_TextChanged({Update-ScreenInfo})
$v.Cap.Add_TextChanged({Update-ScreenInfo})
$v.Screen.Add_SelectionChanged({if ($v.Screen.SelectedIndex -ge 0) {Update-ScreenInfo}})
$v.Goal.Add_SelectionChanged({Update-ScreenInfo})
$v.Signal.Add_SelectionChanged({if ($g.Ready -and $g.A) {Draw-Readings}})
$v.Trace.Add_SizeChanged({if ($g.Ready -and $g.A) {Draw-Readings}})
$v.Trace.Add_MouseLeftButtonDown({
    param($sender,$e)
    if ($g.A -and $sender.ActualWidth -gt 0) {
        $slot=[int][math]::Floor($e.GetPosition($sender).X/$sender.ActualWidth*$g[$g.Series].Stats.Peaks.Count)
        Show-Second $g.Series $slot
    }
})
foreach ($graph in $v.GraphA,$v.GraphB) {
    [Windows.Automation.AutomationProperties]::SetName($graph,((Get-Text 'Frame times, use arrow keys' 'زمن الإطارات، استخدم الأسهم')+' '+$graph.Name.Substring(5)))
    $graph.Add_KeyDown({
        param($sender,$evt)
        if ($evt.Key -in 'Left','Right') {
            $move=if ($evt.Key -eq 'Left') {-1} else {1}
            Show-Second $sender.Name.Substring(5) ($g.Second+$move)
            $evt.Handled=$true
        }
    })
    $graph.Cursor='Hand'
    $graph.Add_SizeChanged({if ($g.Ready -and $g.A) { Draw-Charts; Show-Second $g.Series $g.Second }})
    $graph.Add_MouseLeftButtonDown({
        param($sender,$e)
        [void]$sender.Focus()
        $side=$sender.Name.Substring(5)
        $slot=[int][math]::Floor($e.GetPosition($sender).X/$sender.ActualWidth*$g[$side].Stats.Peaks.Count)
        Show-Second $side $slot
    })
}
foreach ($control in $v.PeakA,$v.PeakB) {
    $control.Add_Click({
        param($sender,$ev)
        $side=$sender.Name.Substring(4)
        if (!$g[$side]) {return}
        Show-Second $side $g[$side].Stats.PeakSecond
        $v.Clue.BringIntoView()
    })
}
$win.Add_SizeChanged({
    $v.RouteArt.Visibility=if ($win.ActualWidth -lt 885) {'Collapsed'} else {'Visible'}
    $font=if ($win.ActualWidth -lt 900) {18} else {23}
    foreach ($k in 'SpeedNumber','LowNumber','TailNumber') {$v[$k].FontSize=$font}
})
$v.Done.Add_Click({$win.Close()})
$win.Add_Closing({ param($sender,$ev); if ($g.Job) {$ev.Cancel=$true} })
Get-Screens
Get-Games
try {Show-History} catch {$v.Status.Text=Get-Text 'Preset folder unavailable. The example still works.' 'ما قدرنا نفتح مجلد الإعدادات. المثال يشتغل.'}
Update-Route
$g.Ready=$true
Paint-Game
if ($TestUI) {
    $win.ShowInTaskbar=$false; $win.ShowActivated=$false; $win.WindowStartupLocation='Manual'; $win.Left=-10000; $win.Top=-10000
    $win.Width=1220;$win.Height=875
    $win.Show(); $win.UpdateLayout()
    $click=[Windows.Controls.Button]::ClickEvent
    if ($v.Detailed.IsChecked -or !$v.Chime.IsChecked) {throw 'Unexpected recording defaults'}
    $v.Cod.RaiseEvent([Windows.RoutedEventArgs]::new($click))
    if ($g.Family -ne 'Cod' -or $v.GameList.SelectedIndex -ne 2 -or !$v.RouteName.Text) {throw 'COD profile selection'}
    $importedPlan=Get-Selections
    $importedPlan.Game+='.exe'
    $v.GameList.SelectedIndex=0
    Set-PlanFields $importedPlan
    if ($v.GameList.SelectedIndex -ne 2 -or $g.Job) {throw 'Cod imported preset did not select the running game correctly'}
    # Exercise the UI's real completion and recovery path before checking the layout.
    $stale=@{GameId=0;Name='cod26-cod';Length=30;Ping=$false;Detailed=$false}
    Start-GameWorker (Get-Selections) $stale
    if (!$g.Job -or !$timer.IsEnabled -or $v.Work.IsEnabled) {throw 'The window did not enter recording mode'}
    $watch=[Diagnostics.Stopwatch]::StartNew()
    $waitFrame=[Windows.Threading.DispatcherFrame]::new()
    $poll=[Windows.Threading.DispatcherTimer]::new()
    $poll.Interval=[timespan]::FromMilliseconds(50)
    $poll.Add_Tick({if (!$g.Job -or $watch.Elapsed.TotalSeconds -ge 20) {$waitFrame.Continue=$false}})
    try {
        $poll.Start()
        [Windows.Threading.Dispatcher]::PushFrame($waitFrame)
    } finally { $poll.Stop() }
    $expectedMessage=Get-Text 'The game closed' 'اللعبة تسكّرت'
    if ($g.Job -or $timer.IsEnabled -or !$v.Status.Text.StartsWith($expectedMessage) -or !$v.Work.IsEnabled -or !$v.Capture.IsEnabled -or $g.A) {
        throw ('Failed recovery after stale recording target. '+$v.Status.Text)
    }
    'Game test recovered from a stopped process through the desktop timer.'
    $v.Route.Text='Map A'
    $v.GameList.IsDropDownOpen=$true; $win.UpdateLayout()
    if (!$v.GameList.IsDropDownOpen -or !$v.GameList.Template.FindName('PART_Popup',$v.GameList)) {throw 'Game list cannot open'}
    $v.GameList.IsDropDownOpen=$false
    $v.Screen.SelectedIndex=1
    $v.Follow.RaiseEvent([Windows.RoutedEventArgs]::new($click))
    if ($v.Target.Text -ne '60') {throw 'Secondary display refresh'}
    $v.Screen.SelectedIndex=0
    $v.Target.Text='240'
    $v.FpsOpen.RaiseEvent([Windows.RoutedEventArgs]::new($click))
    $win.UpdateLayout()
    if (!$v.FpsPage.IsVisible -or $fps.Profile -ne 'Cod' -or $fps.Index -ne 1) {throw 'Higher FPS panel did not open on the selected display'}
    $testRows=@()
    foreach ($titleKey in 'Cod','Rivals') {
        $v['Pick'+$titleKey].RaiseEvent([Windows.RoutedEventArgs]::new($click))
        $number=0
        foreach ($height in '1080','1440','2160') {
            $v['Pick'+$height].RaiseEvent([Windows.RoutedEventArgs]::new($click))
            $win.UpdateLayout()
            if ($fps.Profile -ne $titleKey -or $fps.Index -ne $number -or !$v.FpsPixels.Text.EndsWith($height)) {throw 'Wrong game or output pixels'}
            if ($v.FpsList.Items.Count -ne 5 -or !$v.FpsFirst.Text -or !$v.FpsPath.Text -or !$v.ManualTip.Text) {throw 'Incomplete settings'}
            if ($Language -eq 'ar' -and $v.FpsFirst.Text -notmatch '[\u0600-\u06ff]') {throw 'Missing Arabic translation'}
            if ($v.FpsList.Items[0].Option -eq $null -or !$v.FpsList.Items[0].Why) {throw 'Empty first row'}
            $testRows+=$v.FpsFirst.Text
            if ($v.ManualA.Text -or $v.ManualB.Text) {throw 'Manual entries leaked to a new profile'}
            if (($titleKey -eq 'Cod' -and $number -eq 2) -or ($titleKey -eq 'Rivals' -and $number -eq 1)) {
                & (Join-Path (Split-Path $PSScriptRoot -Parent) 'tests/Views.ps1') $win ('Fps'+$titleKey) $Language
            }
            $v.ManualA.Text='100'
            $v.ManualB.Text='120'
            if ($v.ManualResult.Text -notmatch '\+20' -or $g.A -or $g.B -or $g.Job) {throw 'Typed FPS result not isolated'}
            $number++
        }
    }
    if (@($testRows | Sort-Object -Unique).Count -ne 6) {throw 'Guidance did not change'}
    $v.Pick1080.RaiseEvent([Windows.RoutedEventArgs]::new($click))
    if ($v.ManualB.Text -ne '120') {throw 'Lost local manual readings'}
    $win.Width=760;$win.Height=525;$win.UpdateLayout()
    if (!$v.FpsBack.IsVisible -or $v.FpsScroll.ScrollableHeight -le 0 -or $v.FpsScroll.ScrollableWidth -gt 0) {throw 'Compact settings layout'}
    $v.FpsScroll.ScrollToBottom();$win.UpdateLayout()
    if ($v.FpsScroll.VerticalOffset -le 0) {throw 'Compact guide cannot scroll'}
    $win.Width=1220;$win.Height=875
    $v.FpsBack.RaiseEvent([Windows.RoutedEventArgs]::new($click))
    $win.UpdateLayout()
    if ($v.FpsPage.IsVisible -or !$v.Work.IsVisible -or $g.Family -ne 'Cod' -or $v.Route.Text -ne 'Map A' -or $v.GameList.SelectedIndex -ne 2) {throw 'Browsing tips altered the real recording plan'}
    foreach ($reason in 'TooFewFrames','NoOutput','HelperExit','NoMatch','BadTarget','NoFrames','RecorderResult') {
        Show-CaptureError $reason
        if (!$v.Status.Text -or $v.Status.Text.Contains($reason)) {throw ('No user-facing recovery for '+$reason)}
    }
    Set-Family 'Cod' $true

    & (Join-Path (Split-Path $PSScriptRoot -Parent) 'tests/Views.ps1') $win 'Cod' $Language
    $v.Rivals.RaiseEvent([Windows.RoutedEventArgs]::new($click))
    if ($g.Family -ne 'Rivals' -or $v.GameList.SelectedIndex -ne 3 -or $v.Route.Text) {throw 'Rivals selection or route leak'}
    $importedPlan=Get-Selections
    $importedPlan.Game+='.exe'
    $v.GameList.SelectedIndex=0
    Set-PlanFields $importedPlan
    if ($v.GameList.SelectedIndex -ne 3 -or $g.Job) {throw 'Rivals imported preset did not select the running game correctly'}
    $v.Other.RaiseEvent([Windows.RoutedEventArgs]::new($click))
    if ($g.Family -ne 'Other' -or $v.GameList.SelectedIndex -ne 0) {throw 'Manual game selection'}
    $v.Target.Text='0'
    if (Test-Choices) {throw 'Zero FPS target accepted'}
    $v.Target.Text='120'
    $v.Cap.Text='bad'
    if (Test-Choices) {throw 'Non-numeric cap accepted'}
    $v.Cap.Text='0'
    $v.Rivals.RaiseEvent([Windows.RoutedEventArgs]::new($click))
    $v.Practice.RaiseEvent([Windows.RoutedEventArgs]::new($click))
    $win.UpdateLayout(); Draw-Charts
    if (!$v.SharePicture.IsVisible) {throw 'Picture button missing'}
    if (!$g.Demo -or $v.GraphA.Children.Count -lt 60 -or !$v.SummaryB.Text.Contains('FPS')) { throw 'Game example drawing failed' }
    if (!$v.Budget.Text.Contains('120') -or !$v.TailNumber.Text.Contains('ms') -or $v.Save.IsEnabled) {throw 'Practice measurements'}
    Show-Second 'B' 5
    if ($g.Second -ne 5 -or !$v.Reading.Text.Contains('VRAM')) {throw 'Selecting a bar failed'}
    foreach ($sel in 0,1,2,3) {
        $v.Signal.SelectedIndex=$sel
        $win.UpdateLayout()
        if ($v.Trace.Children.Count -lt 60 -or !$v.TraceScale.Text.StartsWith('B')) {throw ('Timeline failed '+$sel)}
    }
    $v.Signal.SelectedIndex=0
    $v.PeakB.RaiseEvent([Windows.RoutedEventArgs]::new($click))
    if ($g.Series -ne 'B' -or $g.Second -ne $g.B.Stats.PeakSecond) {throw 'B frame shortcut'}
    $v.PeakA.RaiseEvent([Windows.RoutedEventArgs]::new($click))
    if ($g.Series -ne 'A' -or $g.Second -ne $g.A.Stats.PeakSecond) {throw 'A frame shortcut'}
    $v.ScoreScroll.ScrollToHome()
    $win.UpdateLayout()
    Show-Second 'A' 7
    & (Join-Path (Split-Path $PSScriptRoot -Parent) 'tests/Views.ps1') $win 'Rivals' $Language
    & (Join-Path (Split-Path $PSScriptRoot -Parent) 'tests/GameReport.ps1') $g.A $g.B $Language
    $g.B.Samples=@()
    Show-Second 'B' 5
    if ($v.TracePanel.Visibility -ne 'Collapsed') {throw 'Missing data should never produce a chart'}
    $v.Signal.SelectedIndex=0
    $v.Reset.RaiseEvent([Windows.RoutedEventArgs]::new($click))
    if ($g.A -or $g.B -or $g.Job -or $v.SharePicture.IsVisible) {throw 'Reset leaked data'}
    Set-Family 'Other' $true
    $v.GameList.SelectedIndex=1
    $v.Target.Text='180';$v.Cap.Text='60'
    $base=Get-Selections
    Use-Run (Get-MintExample $false) $base
    if ($v.Profiles.IsEnabled -or $v.Target.IsEnabled -or $v.Detailed.IsEnabled -or $v.Duration.IsEnabled) {throw 'Recording controls should be locked between runs'}
    $v.Cap.Text='90'
    Set-Recording $true
    Use-Run (Get-MintExample $true) (Get-Selections)
    Set-Recording $false
    if (!$v.Screen.IsEnabled -or !$v.Follow.IsEnabled -or !$v.Target.IsEnabled -or !$v.Network.IsEnabled) {throw 'Capture parent remained locked after B'}
    if (!$v.Detailed.IsEnabled -or !$v.Duration.IsEnabled) {throw 'Recording controls should unlock after B'}
    $v.ApplyA.RaiseEvent([Windows.RoutedEventArgs]::new($click))
    if ($v.Cap.Text -ne '60') {throw 'Restoring A failed'}
    $v.Undo.RaiseEvent([Windows.RoutedEventArgs]::new($click))
    if ($v.Cap.Text -ne '90') {throw 'Undo failed'}
    $v.Reset.RaiseEvent([Windows.RoutedEventArgs]::new($click))
    $bad=Get-MintExample $true
    $bad.Source='Capture'; $bad.Stats.Seconds=18
    Use-Run $bad (Get-Selections)
    if ($g.A -or !$v.Capture.IsEnabled) {throw 'Partial recording blocked a new A'}
    $a=Get-MintExample $false; $a.Source='Capture'
    Use-Run $a (Get-Selections)
    if ($v.Network.IsEnabled -or $v.Import.IsEnabled -or !$v.Capture.IsEnabled) {throw 'Mixed recording methods allowed'}
    Use-Run $bad (Get-Selections)
    if ($g.A -ne $a -or $g.B) {throw 'Incomplete recording changed the pair'}
    $v.Cap.Text='0'
    if ($v.Advice.Text -ne (Get-FrameAdvice $g.A.Setup.Family $g.A $g.A.Setup.Goal $g.A.Setup.Target $g.A.Setup.Cap $g.A.Setup.Generated)) {throw 'Advice failed to follow current result'}
    $b=Get-MintExample $true; $b.Source='Capture'
    Use-Run $b (Get-Selections)
    if (!$g.B -or !$v.Import.IsEnabled -or !$v.Capture.IsEnabled) {throw 'Pair did not unlock'}
    $wrong=Get-MintExample $true; $wrong.Source='File';$wrong.Stats.App='Steam.exe'
    Use-Run $wrong (Get-Selections)
    if ($g.A -ne $a -or $g.B -ne $b) {throw 'Launcher replaced the actual pair'}
    $win.Width=760; $win.Height=525; $win.UpdateLayout()
    if ($v.SharePicture.ActualWidth -lt 72 -or $v.Practice.ActualWidth -lt 57 -or $v.Done.ActualHeight -lt 25) {throw 'Small screen controls lost'}
    if ($v.RouteArt.IsVisible) {throw 'Compact mode missing'}
    $spot=$v.Capture.TranslatePoint([Windows.Point]::new(0,0),$win)
    if ($spot.Y -lt 15 -or $spot.Y+$v.Capture.ActualHeight -gt $win.ActualHeight -or $v.Capture.ActualWidth -lt 70) {throw 'Record button clipped at small size'}
    $win.Close()
    'Both frame charts, all four sensor views, missing readings, restore and undo passed.'
    return
}
try {[void]$win.ShowDialog()} finally { $timer.Stop() }
if (!$g.A -or $g.Demo) { Show-Cancelled; return }
foreach ($side in 'A','B') {
    if ($g[$side]) {$v['Summary'+$side].Text; $g[$side].Path}
}
$v.Lead.Text
