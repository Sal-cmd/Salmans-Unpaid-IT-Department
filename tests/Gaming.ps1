# Offline fixtures only. No download, elevation, recording, probes or hardware queries.
$ErrorActionPreference='Stop'
$directory=Join-Path (Split-Path $PSScriptRoot -Parent) 'src'
. (Join-Path $directory 'Tools.ps1') -Task functions
. (Join-Path $directory 'Gaming.ps1')
Initialize-Frames
function Check-Game($Condition,$Message) { if (!$Condition) {throw $Message} }
$root=Join-Path ([IO.Path]::GetTempPath()) ('Mint-game-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($root)
try {
    $demoData=@(@{At=22;Cpu=42},@{At=1.2;Cpu=40;Gpu=77;Local=-1;Web='invalid';Disk=[double]::NaN},@{At=0;Vram=4400;Cpu=999},@{At='bad'})
    $checked=@(ConvertTo-MintSamples $demoData 20)
    Check-Game ($checked.Count -eq 2 -and $checked[0].At -eq 0 -and $null -eq $checked[0].Cpu -and $checked[1].Gpu -eq 77 -and $checked[1].Local -eq -1 -and $null -eq $checked[1].Disk -and $null -eq $checked[1].Web) 'Sidecar validation'
    $file=Join-Path $root 'a test [1].csv'
    $csv=@('Application,ProcessID,SwapChainAddress,CPUStartQPC,FrameTime,GPUBusy')
    $csv+=@(foreach ($i in 1..100) {
        $duration=if ($i -eq 50) {50} else {10}
        '"test,game.exe",53,0x1,'+($i*100000)+','+$duration+',5.5'
    })
    $csv+=@(1..40|ForEach-Object {'test2,21,0x1,100,20,NA'})
    $csv+=@(1..45|ForEach-Object {'test2,21,0x2,100,30,NA'})
    $csv+=@('test,53,0x1,0,NaN,2','test,53,0x1,0,-4,2','test,53,0x1,0,0,2','garbage')
    [IO.File]::WriteAllLines($file,[string[]]$csv)
    $r=[Mint12.Frames]::Read($file,0)
    Check-Game ($r.Count -eq 100 -and $r.Streams -eq 3 -and $r.App -eq 'test,game.exe' -and $r.Skipped -eq 4) 'CSV stream selection'
    Check-Game ($r.Low -eq 20 -and $r.Spikes -eq 1 -and $r.Peaks[0] -eq 50 -and $r.Worst -eq 50 -and [math]::Abs($r.Average-96.153846) -lt 0.0001) 'Known timings or 1% low'
    $other=[Mint12.Frames]::Read($file,21)
    Check-Game ($other.Process -eq 21 -and $other.Streams -eq 2 -and $other.Count -eq 45 -and $other.Spikes -eq 45) 'Process and chain selection'
    foreach ($invalid in @('no,csv','FrameTime','FrameTime'+[Environment]::NewLine+'0')) {
        [IO.File]::WriteAllText($file,[string]$invalid)
        $failed=$false
        try {$null=[Mint12.Frames]::Read($file,0)} catch {$failed=$true}
        Check-Game $failed 'Bad file returned a score'
    }
    $legacy=@('Application,ProcessID,SwapChainAddress,MsBetweenPresents')+@(1..600 | ForEach-Object {'alpha.exe,7,abc,25.0'})
    [IO.File]::WriteAllLines($file,[string[]]$legacy)
    $r=[Mint12.Frames]::Read($file,7)
    $copy=Join-Path $root 'copy.csv'
    [IO.File]::Copy($file,$copy)
    $srcA=@{Path=$file}; $srcB=@{Path=$copy}
    Check-Game ((Test-SameRecording $srcA $srcA) -and (Test-SameRecording $srcA $srcB)) 'Reused recording accepted'
    [IO.File]::WriteAllText($copy,([IO.File]::ReadAllText($copy).Replace('25.0','20.0')))
    Check-Game (!(Test-SameRecording $srcA $srcB)) 'Different files rejected'
    Check-Game ($r.Average -eq 40 -and $r.Low -eq 40 -and !$r.Spikes) 'Legacy input or threshold'
    foreach ($Language in 'en','ar') {
        $before=Get-MintExample $false; $after=Get-MintExample $true
        Check-Game ($before.Stats.Spikes -gt $after.Stats.Spikes -and $before.Stats.Average -gt $after.Stats.Average -and $before.Stats.Low -lt $after.Stats.Low) 'Demo must explain the FPS tradeoff'
        Check-Game ((Get-DeltaNote $before $after).Contains('B − A')) 'A/B message'
        $after.Source='File'
        Check-Game (!(Get-DeltaNote $before $after).Contains('B − A')) 'Mixed sources compared'
        $after.Source='Demo'
        $after.Stats.App='Another.exe'
        Check-Game (!(Get-DeltaNote $before $after).Contains('B − A')) 'Mixed games compared'
        $after.Stats.App=$before.Stats.App
        $after.Stats.Seconds=30
        Check-Game (!(Get-DeltaNote $before $after).Contains('B − A')) 'Unequal duration'
        Check-Game ((Get-MonitorAdvice 60 144 90) -ne (Get-MonitorAdvice 165 144 144)) 'Cap and refresh checks'
        $first=Get-PingHint $before 4
        $before.Samples[4].Web=120
        $second=Get-PingHint $before 4
        $before.Samples[4].Local=99
        $third=Get-PingHint $before 4
        Check-Game ($first -ne $second -and $second -ne $third) 'Local vs internet'
        $before.Samples=@()
        Check-Game ((Get-PingHint $before 4) -ne $first) 'Missing samples'
        Check-Game ((Get-TuneAdvice 0 $before 120) -ne (Get-TuneAdvice 1 $before 120)) 'Tuning'
    }
    & {
        function Get-MintFolder { $root }
        $plan=[pscustomobject]@{Game='Fixture';Cap=0;Target=144;Goal=1;Screen='Monitor';Note='ظلال';Length=60}
        $first=Save-GamePlan $plan (Get-MintExample $true)
        $second=Save-GamePlan $plan ([pscustomobject]@{Stats=$r;Source='File'})
        $list=@(Read-GamePlans)
        Check-Game ($first -ne $second) 'Saved paths collided'
        Check-Game ($list.Count -eq 2) ('Saved preset count '+$list.Count)
        Check-Game (@($list | Where-Object {$_.Score}).Count -eq 1) 'Exclude practice scores'
        Check-Game ($list[0].Setup.Note -eq 'ظلال') 'Arabic preset note did not round-trip'
        [IO.File]::WriteAllText((Join-Path $root 'SalmanIT-Game-bad.json'),'{')
        Check-Game (@(Read-GamePlans).Count -eq 2) 'Corrupt profile not ignored'
        [IO.File]::WriteAllText((Join-Path $root 'PresentMon-2.6.1-x64.exe'),'test')
        $blocked=$false
        try {$null=Get-PresentMonBinary} catch {$blocked=$true}
        Check-Game $blocked 'Unexpected helper was accepted'
    }
} finally { if ([IO.Directory]::Exists($root)) {[IO.Directory]::Delete($root,$true)} }
'Gaming tests passed. Known FPS and lows, multiple sources, bad files, ping, presets, integrity and bilingual comparisons.'
