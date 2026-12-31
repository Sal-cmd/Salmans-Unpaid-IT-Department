# Read-only profiles. Exact executable names are hints, never authority to start a capture.
function Get-GameFamily([string]$App) {
    $name=($App.Trim() -replace '^.*[\\/]','' -replace '\.exe$','')
    switch -Regex ($name) {
        '^(?:cod|cod26|cod26-cod(?:26)?|ModernWarfare4)$' {return 'Cod'}
        '^(?:Marvel-Win64-Shipping(?:_pgo)?|MarvelRivals-Win64-Shipping|MarvelRivals|Rivals-Win64-Shipping)$' {return 'Rivals'}
        '(^bootstrapper|launcher|crashreport|^steam$|^battle\.net$|^explorer$|^xboxpcapp$|^gamebar$|^losslessscaling$)' {return 'Launcher'}
    }
    'Other'
}
function Get-MatchLabel([string]$Family) {
    switch ($Family) {
        Cod {'Call of Duty'}
        Rivals {'Marvel Rivals'}
        default {Get-Text 'Other games' 'ألعاب أخرى'}
    }
}
function Get-TestRoute([string]$Family) {
    switch ($Family) {
        Cod {
            [pscustomobject]@{
                Title=(Get-Text 'Private match' 'مباراة خاصة')
                Prep=(Get-Text 'Wait for shaders to finish if shown. Use the same map, loadout and bot count.' 'انتظر اكتمال الشيدرز إذا ظهر شريطها. ثبّت الخريطة والعتاد وعدد البوتات.')
                Play=(Get-Text 'Start at one landmark. Sprint to cover, aim, fire and return. Repeat the loop.' 'ابدأ من علامة ثابتة. اركض للساتر، صوّب، أطلق وارجع. كرّر المسار.')
                Test=(Get-Text 'Try shadows one step lower. Keep render resolution fixed. Restore shadows if visibility suffers.' 'نزّل الظلال درجة وثبّت دقة الرندر. رجّع الظلال إذا ساءت الرؤية.')
                Note=(Get-Text 'Map, loadout and bots' 'الخريطة والعتاد وعدد البوتات')
            }
        }
        Rivals {
            [pscustomobject]@{
                Title=(Get-Text 'Practice Range' 'ساحة التدريب')
                Prep=(Get-Text 'Choose one hero and one group of targets. Warm up with a full ability rotation.' 'اختَر بطل واحد ومجموعة أهداف ثابتة. جرّب كل القدرات قبل التسجيل.')
                Play=(Get-Text 'Strafe, fire and use the same abilities in order. Repeat from the same spot.' 'تحرّك يمين ويسار، أطلق واستخدم القدرات بنفس الترتيب. كرّر من نفس المكان.')
                Test=(Get-Text 'Try effects quality one step lower if available. Restore it if ability cues become harder to see.' 'جرّب خفض جودة المؤثرات درجة إذا متاح. رجّعها إذا صعب تمييز القدرات.')
                Note=(Get-Text 'Hero and practice route' 'البطل ومسار التدريب')
            }
        }
        default {
            [pscustomobject]@{
                Title=(Get-Text 'Repeatable route' 'مسار ثابت')
                Prep=(Get-Text 'Open a game and warm up in a scene you can repeat. Keep resolution and upscaling fixed.' 'شغّل لعبتك واختر مشهد تقدر تكرّره. ثبّت الدقة وطريقة رفعها.')
                Play=(Get-Text 'Use the same starting point and actions. Avoid loading screens and menus.' 'ابدأ من نفس الموقع وكرّر نفس الحركات. تجنّب شاشات التحميل والقوائم.')
                Test=(Get-Text 'Try one graphics setting and undo it if the result is worse.' 'غيّر إعداد رسومي واحد ورجّعه إذا النتيجة أسوأ.')
                Note=(Get-Text 'Route or scene' 'المسار أو المشهد')
            }
        }
    }
}
function Get-FrameAdvice($Family,$Run,[int]$Goal,[int]$Target,[int]$Cap,[bool]$Generated) {
    if ($Generated) {
        return (Get-Text 'Generated frames can change the overlay FPS. Use the same mode in A and B. For a base FPS test, turn off frame generation and external scaling in both runs.' 'الإطارات المولّدة تغيّر رقم العداد. ثبّت وضعها في التجربتين. لقياس الأداء الأساسي عطّل توليد الإطارات وبرنامج التحجيم في التجربتين.')
    }
    if ($Cap -gt 0 -and $Cap -lt $Target) {
        return (Get-Text 'Your game cap is below your target. Check the gameplay limit first. Keep the other settings unchanged.' 'الحد أقل من هدفك. راجع حد الإطارات داخل اللعب أول وخلّ باقي الإعدادات ثابتة.')
    }
    if ($Family -notin 'Cod','Rivals' -or $Goal -eq 1) {return (Get-TuneAdvice $Goal $Run $Target)}
    if (!$Run) {return (Get-TestRoute $Family).Test}
    if ($Run.Stats.Low -ge $Target -and $Run.Stats.OverTwice($Target) -eq 0) {
        return (Get-Text 'Your slowest 1% met the target. Keep these settings and confirm in another run.' 'أبطأ ١٪ وصلت لهدفك. خلّ الإعدادات وجرّب مرة ثانية للتأكيد.')
    }
    if ($Run.Stats.Average -ge $Target -and (!$Cap -or $Cap -gt $Target)) {
        $where=if ($Family -eq 'Cod') {Get-Text 'Gameplay FPS limit' 'حد إطارات اللعب'} else {Get-Text 'Display settings · Frame Rate Limit' 'إعدادات العرض · حد الإطارات'}
        return $where+'   /   '+((Get-Text 'Try {0} FPS. Peak FPS may fall. Compare 1% lows and restore the old limit if it feels worse.' 'جرّب {0} إطار. ممكن تقل أعلى إطارات. قارن أبطأ ١٪ ورجّع الحد القديم إذا ساءت التجربة.') -f $Target)
    }
    return (Get-TestRoute $Family).Test
}
function Test-IncompleteRun($Stats,$Setup) {
    return ($Setup.Length -gt 0 -and ($Stats.Seconds -lt $Setup.Length*0.85 -or $Stats.Seconds -gt $Setup.Length*1.15))
}
function Test-PlanMatch($A,$B) {
    if (!$A -or !$B) {return $false}
    foreach ($field in 'Game','Family','Route','Target','Cap','Screen','Length','Goal','Note','Generated','Detailed','Network') {
        if ([string]$A.$field -cne [string]$B.$field) {return $false}
    }
    $true
}
function Get-PairIssue($A,$B) {
    if (!$A -or !$B) {return ''}
    if ($A.Source -ne $B.Source -or $A.Stats.App -ne $B.Stats.App -or $A.Stats.Metric -ne $B.Stats.Metric -or
        !$A.Stats.App -or $A.Stats.App -eq 'CSV' -or $A.Setup.Family -ne $B.Setup.Family) {
        return (Get-Text 'Game or metric mismatch. Use the same game. CSV files need a matching Application column.' 'اللعبة أو المقياس مختلف. اختَر نفس اللعبة وتأكد من وجود عمود Application في الملفين.')
    }
    if ($A.Setup.Route -ne $B.Setup.Route -or $A.Setup.Target -ne $B.Setup.Target -or [bool]$A.Setup.Generated -ne [bool]$B.Setup.Generated) {
        return (Get-Text 'Match the route, target and frame generation setting before comparing.' 'ثبّت المسار والهدف ووضع توليد الإطارات قبل المقارنة.')
    }
    if ($A.Source -eq 'File' -and [bool]$A.RecordedSetup -ne [bool]$B.RecordedSetup) {
        return (Get-Text 'Only one file has saved settings. Keep each Mint CSV with its matching .mint.json file and try again.' 'ملف واحد بس معه الإعدادات. خلّ كل CSV بجانب ملف .mint.json المطابق وجرّب من جديد.')
    }
    if (($A.Source -eq 'Capture' -or $A.RecordedSetup) -and
        ((Test-IncompleteRun $A.Stats $A.Setup) -or (Test-IncompleteRun $B.Stats $B.Setup) -or $A.Setup.Length -ne $B.Setup.Length -or
        $A.Setup.Detailed -ne $B.Setup.Detailed -or [bool]$A.Setup.Network -ne [bool]$B.Setup.Network)) {
        return (Get-Text 'Repeat both full runs with the same recording mode.' 'كرّر التجربتين كاملتين بنفس طريقة التسجيل.')
    }
    if ($A.Stats.Seconds -lt 10 -or $B.Stats.Seconds -lt 10 -or [math]::Abs($A.Stats.Seconds-$B.Stats.Seconds) -gt [math]::Max(2.0,$A.Stats.Seconds*0.08) -or ($A.Setup.Screen -and $B.Setup.Screen -and $A.Setup.Screen -ne $B.Setup.Screen)) {
        return (Get-Text 'Repeat on the same monitor for the same duration. Record at least 10 seconds per run.' 'كرّر التجربة على نفس الشاشة ولنفس المدة، عشر ثواني على الأقل لكل مرة.')
    }
    ''
}

function Get-GuidanceResolution([string]$Display) {
    # Use the selected display as a starting point. The player confirms their game output.
    if ($Display -match '\b3840\s*[×x]\s*2160\b') {return 2}
    if ($Display -match '\b2560\s*[×x]\s*1440\b') {return 1}
    return 0
}
function Get-ManualFpsChange([string]$Before,[string]$After) {
    $readings=@()
    foreach ($inputValue in $Before,$After) {
        if (!$inputValue.Trim()) {continue}
        $number=$inputValue.Trim() -replace '[,٫]','.'
        foreach ($i in 0..9) {$number=$number.Replace([char](1632+$i),[char](48+$i))}
        if ($number -notmatch '^[0-9]{1,4}(?:\.[0-9])?$' -or [double]$number -lt 1 -or [double]$number -gt 1000) {
            return (Get-Text 'Enter 1–1000 FPS, with up to one decimal.' 'اكتب من ١ إلى ١٠٠٠ مع منزلة عشرية واحدة كحد أقصى.')
        }
        $readings+=[double]$number
    }
    if ($readings.Count -ne 2) {return (Get-Text 'Enter both readings to see the difference.' 'أدخل القراءتين عشان تشوف الفرق.')}
    $change=$readings[1]-$readings[0]
    if ($change -eq 0) {return (Get-Text 'Manual · No change in FPS' 'يدوي · نفس عدد الإطارات')}
    $prefix=Get-Text 'Manual' 'يدوي'
    return ('{0}  ·  {1:+0.0;-0.0;0} FPS  ({2:+0.0;-0.0;0}%)' -f $prefix,$change,(100.0*$change/$readings[0]))
}
function Get-MintGameIndex($Games,[string]$Family) {
    if ($Family -notin 'Cod','Rivals') {return 0}
    $matchesFound=@(for ($i=0;$i -lt $Games.Count;$i++) {
        if ((Get-GameFamily $Games[$i].ProcessName) -eq $Family) { $i+1 }
    })
    # A game hub can stay open alongside the actual game. Only prefer a single specific name.
    $specific=@(foreach ($index in $matchesFound) {
        if ($Games[$index-1].ProcessName -match '^(?:cod26-cod|Marvel-Win64-Shipping(?:_pgo)?)$') {$index}
    })
    if ($specific.Count -eq 1) {return $specific[0]}
    if ($matchesFound.Count -eq 1) {return $matchesFound[0]}
    return 0
}
