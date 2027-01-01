#requires -Version 5.1
# Only synthetic frame timings. No game process, network or administrator rights required.
$ErrorActionPreference='Stop'
$src=Join-Path (Split-Path $PSScriptRoot -Parent) 'src'
. (Join-Path $src 'Tools.ps1') -Task functions -Language en
. (Join-Path $src 'Gaming.ps1')
Initialize-Frames
function Assert-Profile($Ok,[string]$Why) {if (!$Ok) {throw $Why}}
foreach ($name in 'cod','COD.EXE','cod26-cod.exe','cod26.exe','ModernWarfare4') {
    Assert-Profile ((Get-GameFamily $name) -eq 'Cod') 'Missed COD process'
}
foreach ($name in 'Marvel-Win64-Shipping','MarvelRivals.exe','Marvel-Win64-Shipping_pgo.exe','C:\Games\Marvel-Win64-Shipping.exe') {
    Assert-Profile ((Get-GameFamily $name) -eq 'Rivals') 'Missed Rivals process'
}
foreach ($name in 'codLauncher','MarvelRivals_Launcher.exe','bootstrapper.exe','Steam','LosslessScaling','EpicGamesLauncher') {
    Assert-Profile ((Get-GameFamily $name) -eq 'Launcher') 'Launcher mistaken for game'
}
foreach ($name in 'Discord','BlackOpsColdWar.exe','ModernWarfare','cod25-cod.exe','CoD-helper','MarvelEditor.exe','Codec','Rivals2','notcod.exe') {
    Assert-Profile ((Get-GameFamily $name) -eq 'Other') 'False game recognition'
}
$root=Join-Path ([IO.Path]::GetTempPath()) ('Mint-trial-'+[guid]::NewGuid().ToString('N'))
$priorCulture=[Threading.Thread]::CurrentThread.CurrentCulture
[void][IO.Directory]::CreateDirectory($root)
$count=0
try {
    $csv=Join-Path $root 'SalmanIT-Frames-practice.csv'
    $header="Application,ProcessID,SwapChainAddress,FrameTime`n"
    foreach ($culture in 'en-US','ar-QA','fr-FR') {
        [Threading.Thread]::CurrentThread.CurrentCulture=[Globalization.CultureInfo]::GetCultureInfo($culture)
        foreach ($app in 'cod.exe','Marvel-Win64-Shipping.exe') {
            foreach ($hz in 60,120,144,165,240,280,360,540,1000) {
                $duration=(1000.0/$hz).ToString('R',[Globalization.CultureInfo]::InvariantCulture)
                $row="$app,12,abc,$duration`n"
                [IO.File]::WriteAllText($csv,$header+($row*($hz*30)))
                $r=[Mint12.Frames]::Read($csv,12)
                Assert-Profile ([math]::Abs($r.Average-$hz) -lt 0.00001 -and [math]::Abs($r.Low-$hz) -lt 0.00001 -and $r.OverTwice($hz) -eq 0) "Cadence $hz"
                Assert-Profile ($r.App -eq $app -and $r.Peaks.Count -eq 30) 'Wrong stream or duration'
                $count++
            }
        }
    }
    $row="cod.exe,27,abc,10.0`n"
    [IO.File]::WriteAllText($csv,$header+($row*98)+"cod.exe,27,abc,20.0`ncod.exe,27,abc,50.0`n")
    $r=[Mint12.Frames]::Read($csv,27)
    Assert-Profile ($r.P99Ms -eq 20 -and $r.Low -eq 20 -and $r.OverTwice(100) -eq 1 -and $r.OverTwice(240) -eq 100) 'P99, 1% low or strict budget cut-off'
    foreach ($n in 0,1001) {
        $bad=$false
        try {$null=$r.OverTwice($n)} catch {$bad=$true}
        Assert-Profile $bad 'Out of range target accepted'
    }
    # A higher volume of late frames can be caused by a higher frame rate.
    # At 240 FPS both of these fixed runs miss the 8.33 ms threshold.
    $comparisonCsv=Join-Path $root 'HighTarget.csv'
    $stable=@(foreach ($dt in 10,9) {
        $interval="cod26-cod.exe,12,abc,$dt"+[Environment]::NewLine
        [IO.File]::WriteAllText($comparisonCsv,$header+($interval*[int][math]::Floor(30000/$dt)))
        [pscustomobject]@{Source='Capture';Stats=[Mint12.Frames]::Read($comparisonCsv,12);Setup=@{Target=240}}
    })
    foreach ($Language in 'en','ar') {
        $higher=Get-PairVerdict $stable[0] $stable[1]
        $lower=Get-PairVerdict $stable[1] $stable[0]
        Assert-Profile ($higher -match '^B led|أفضل في ب' -and $lower -match '^A led|أفضل في أ') 'High target hid the FPS change'
        $stable[1].Stats.Worst=47
        Assert-Profile ((Get-PairVerdict $stable[0] $stable[1]) -match 'Mixed|متباينة') 'Worse hitch incorrectly dismissed'
        $stable[1].Stats.Worst=9
    }
    foreach ($Language in 'en','ar') {
        $a=Get-MintExample $false
        $b=Get-MintExample $true
        foreach ($run in $a,$b) {
            $run | Add-Member Setup ([pscustomobject]@{Family='Rivals';Screen='2';Route='Hero 1';Target=144;Generated=$false;Length=60;Detailed=$false})
        }
        Assert-Profile ((Get-DeltaNote $a $b).Contains('B − A')) 'No verdict for valid comparison'
        $changes=@{Family='Cod';Route='other hero';Screen='3';Target=240;Generated=$true}
        foreach ($k in $changes.Keys) {
            $orig=$b.Setup.$k;$b.Setup.$k=$changes[$k]
            Assert-Profile (!(Get-DeltaNote $a $b).Contains('B − A')) ('Incorrect verdict '+$k)
            $b.Setup.$k=$orig
        }
        $a.Source=$b.Source='Capture'
        $b.Setup.Detailed=$true
        Assert-Profile ([bool](Get-PairIssue $a $b)) 'Different capture modes accepted'
        $b.Setup.Detailed=$false
        $a.Source=$b.Source='File'
        $a | Add-Member RecordedSetup $a.Setup
        Assert-Profile ([bool](Get-PairIssue $a $b)) 'Mixed recorded and bare files accepted'
        $b | Add-Member RecordedSetup $b.Setup
        Assert-Profile (!(Get-PairIssue $a $b)) 'Matching recordings refused'
        Assert-Profile (Test-PlanMatch $a.Setup $b.Setup) 'Same settings differ'
        $b.Setup.Detailed=$true
        Assert-Profile (!(Test-PlanMatch $a.Setup $b.Setup)) 'Score assigned to mismatched preset'
        Assert-Profile ([bool](Get-PairIssue $a $b)) 'Different imported capture modes accepted'
        $b.Setup.Detailed=$false
        $b.Stats.Seconds=29
        $a.Stats.Seconds=29
        Assert-Profile ([bool](Get-PairIssue $a $b)) 'Two truncated files accepted'
        $a.Source=$b.Source='Capture'
        $a.Stats.Seconds=60
        $b.Stats.Seconds=25
        Assert-Profile ([bool](Get-PairIssue $a $b)) 'Partial run compared'
        Assert-Profile ((Get-TestRoute 'Cod').Prep -ne (Get-TestRoute 'Rivals').Prep) 'Routes must be different'
        $cod=Get-FrameAdvice 'Cod' $a 0 144 0 $false
        $rivals=Get-FrameAdvice 'Rivals' $a 0 144 0 $false
        Assert-Profile ($cod -ne $rivals -and $rivals.Contains('144')) 'Cap advice'
        Assert-Profile ((Get-FrameAdvice 'Rivals' $a 0 144 0 $true) -ne $rivals) 'Generated frames caution missing'
        Assert-Profile ((Get-FrameAdvice 'Cod' $a 0 144 60 $false) -ne $cod) 'Game cap ignored'
    }
    $side=[IO.Path]::ChangeExtension($csv,'.mint.json')
    Assert-Profile (Save-RunDetails $csv $r @() $null) 'Could not save test details'
    $guarded=[IO.File]::ReadAllText($side)
    Assert-Profile (!(Save-RunDetails $csv $r @() $null)) 'Overwritten metadata'
    Assert-Profile ([IO.File]::ReadAllText($side) -eq $guarded) 'Existing capture details were overwritten'
    if ($env:OS -eq 'Windows_NT') {
        $side=[IO.Path]::ChangeExtension($csv,'.mint.json')
        $sample=[pscustomobject]@{At=0;Cpu=19;Gpu=46;Local=1;Web=18}
        [IO.File]::WriteAllText($side,("[" + ($sample | ConvertTo-Json -Compress) + "]"))
        Assert-Profile ((Import-FrameRun $csv).Samples.Count -eq 1) 'Legacy sidecar lost'
        $plan=@{Game='cod';Family='Cod';Screen='Display 1';Route='تجربة';Target=240;Cap=0;Generated=$false;Length=60;Detailed=$false;Goal=0;Note='A'}
        $data=@{Schema=2;Setup=$plan;Samples=@($sample);Frames=$r.Count;FileHash=(Get-FileHash -LiteralPath $csv -Algorithm SHA256).Hash}
        [IO.File]::WriteAllText($side,($data | ConvertTo-Json -Depth 5))
        $replay=Import-FrameRun $csv
        Assert-Profile ($replay.RecordedSetup.Route -eq 'تجربة' -and $replay.Samples.Count -eq 1) 'Saved route could not be read'
        [IO.File]::AppendAllText($csv,"`n")
        $changed=Import-FrameRun $csv
        Assert-Profile (!$changed.RecordedSetup -and !$changed.Samples.Count) 'Modified CSV inherited stale metadata'
    }
} finally {
    [Threading.Thread]::CurrentThread.CurrentCulture=$priorCulture
    if ([IO.Directory]::Exists($root)) {[IO.Directory]::Delete($root,$true)}
}
"Passed $count synthetic game captures, high refresh timing, labels and fair comparisons."
$hub=[pscustomobject]@{ProcessName='cod'}
$game=[pscustomobject]@{ProcessName='cod26-cod'}
$mr=[pscustomobject]@{ProcessName='Marvel-Win64-Shipping'}
Assert-Profile ((Get-MintGameIndex @($hub,$game,$mr) 'Cod') -eq 2) 'Hub chosen over MW4'
Assert-Profile ((Get-MintGameIndex @($hub,$game,$mr) 'Rivals') -eq 3) 'Rivals choice'
Assert-Profile ((Get-MintGameIndex @($game,$game) 'Cod') -eq 0) 'Multiple targets need user selection'
Assert-Profile ((Get-MintGameIndex @($mr,$mr) 'Rivals') -eq 0) 'Ambiguous Rivals targets'
Assert-Profile ((Get-MintGameIndex @($hub) 'Rivals') -eq 0) 'Unexpected unrelated target'
foreach ($case in @(@('Display 1 · 1920 × 1080 · 144 Hz',0),@('2560 × 1440',1),@('3840x2160',2),@('Display 2',0))) {
    Assert-Profile ((Get-GuidanceResolution $case[0]) -eq $case[1]) 'Resolution suggestion'
}
$settings=Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $src 'FpsGuide.json') | ConvertFrom-Json
foreach ($Language in 'en','ar') {
    $prompts=@()
    foreach ($title in 'Cod','Rivals') {
        $gameTips=$settings.$title
        Assert-Profile ($gameTips.options.Count -eq 3 -and $gameTips.path.$Language -and $gameTips.fallback.$Language) 'Missing settings'
        foreach ($pick in 0,1,2) {
            $entry=$gameTips.options[$pick]
            Assert-Profile ($entry.size -eq @('1920 × 1080','2560 × 1440','3840 × 2160')[$pick]) 'Resolution mismatch'
            Assert-Profile ($entry.rows.Count -eq 5 -and $entry.first.$Language) 'Missing first change'
            Assert-Profile ($entry.rows.value -contains @('Native · 100%','Quality','Balanced')[$pick]) 'Missing scaling setting'
            foreach ($item in $entry.rows) {
                Assert-Profile ($item.label -and $item.value -and $item.note.$Language) 'Incomplete recommendation'
            }
            $prompts+=$entry.first.$Language
        }
    }
    Assert-Profile (@($prompts | Sort-Object -Unique).Count -eq 6) 'Duplicate settings'
    Assert-Profile ((Get-ManualFpsChange '١٢٠٫٠' '144,0') -match '\+20') 'Manual decimal and Arabic numerals'
    Assert-Profile ((Get-ManualFpsChange '200' '150') -match '-25') 'FPS regression reported incorrectly'
    foreach ($bad in '0','1001','NaN','-1','1e2','1.20','1.2.3','') {
        Assert-Profile ((Get-ManualFpsChange $bad '240') -notmatch '%') 'Invalid FPS accepted'
    }
}
'Six higher FPS presets, two languages, process choices and manual comparison passed.'
