#requires -Version 5.1
# This integration test is restricted to a disposable GitHub-hosted Windows runner.
$ErrorActionPreference='Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_ENVIRONMENT -ne 'github-hosted') { throw 'Hosted test only' }
$dir=Join-Path (Split-Path $PSScriptRoot -Parent) 'src'
. (Join-Path $dir 'Tools.ps1') -Task functions
. (Join-Path $dir 'DriverEngine.ps1')
. (Join-Path $dir 'Gaming.ps1')
Initialize-Frames
if (!(Test-DriverAdmin)) {throw 'Runner missing tracing permissions'}
$device=Get-SourceModel 'ASUS' 'ROG STRIX X870-A GAMING WIFI' '' 'Windows 11'
try {
    $table=Get-BoardPage $device
    Write-Output ('ASUS product page matches: '+(($table.Keys | Sort-Object) -join ', '))
} catch {Write-Output ('ASUS returned no verifiable data. Expected fallback: '+$_.Exception.GetBaseException().Message)}
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
[xml]$x='<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" Width="540" Height="310" Background="#0C1724" Title="Mint test"><StackPanel Margin="20"><TextBlock Name="Value" Foreground="#63E5C2" FontSize="28"/><ProgressBar Name="Progress" Height="12"/></StackPanel></Window>'
$w=[Windows.Markup.XamlReader]::Load([Xml.XmlNodeReader]::new($x))
$tb=$w.FindName('Value');$bar=$w.FindName('Progress')
$w.Show()
Add-Type -Path (Join-Path $PSScriptRoot 'FrameWindow.cs')
$drawer=[FrameWindow]::new(([Windows.Interop.WindowInteropHelper]::new($w)).Handle)
. (Join-Path $dir 'GameReport.ps1')
$pair=@{}
try {
    foreach ($take in 'A','B') {
        Write-Output ('Starting the full 60-second test for '+$take)
        $poll=[Windows.Threading.DispatcherTimer]::new()
        $poll.Interval=[timespan]::FromMilliseconds(15)
        $state=@{Frame=0;Done=$false}
        $control=[hashtable]::Synchronized(@{Phase='Get'})
        $req=@{GameId=$PID;Name=(Get-Process -Id $PID).ProcessName;Length=60;Ping=$false;Detailed=$false}
        $req.Plan=[pscustomobject]@{Game=$req.Name;Family='Other';Route='Direct3D';Target=60;Cap=0;Generated=$false;Length=60;Detailed=$false;Screen='Synthetic';Goal=0;Network=$false;Note="Hosted $take"}
        $worker=[Management.Automation.PowerShell]::Create()
        $work={
            param($Root,$Req,$ProgressData)
            $ErrorActionPreference='Stop'
            . (Join-Path $Root 'Tools.ps1') -Task functions
            . (Join-Path $Root 'Gaming.ps1')
            Initialize-Frames
            Invoke-MintCapture $Req $ProgressData
        }
        [void]$worker.AddScript($work.ToString()).AddArgument($dir).AddArgument($req).AddArgument($control)
        $future=$worker.BeginInvoke()
        $frame=[Windows.Threading.DispatcherFrame]::new()
        $poll.Add_Tick({
            $state.Frame++
            $state.Result=$drawer.Draw()
            $tb.Text='Mint · UI refresh '+$state.Frame
            $bar.Value=$state.Frame%100
            if ($future.IsCompleted) {$frame.Continue=$false}
        })
        try {
            $poll.Start()
            [Windows.Threading.Dispatcher]::PushFrame($frame)
            'DXGI presentations attempted: {0}, HRESULT {1}, capture phase {2}, exit {3}.' -f $state.Frame,$state.Result,$control.Phase,$control.Exit
            if ($control.File -and [IO.File]::Exists($control.File)) {
                $lines=@([IO.File]::ReadAllLines($control.File))
                'Synthetic CSV lines: '+$lines.Count
                if ($lines.Count) { $lines[0] }
            }
            $rows=@($worker.EndInvoke($future))
            if ($worker.Streams.Error.Count) {throw $worker.Streams.Error[0].Exception}
            if ($rows.Count -ne 1 -or $rows[0].Stats.Count -lt 30) { throw 'No frame data in the WPF test' }
            $r=$rows[0]
            if ($r.Stats.Seconds -lt 57 -or $r.Stats.Seconds -gt 63 -or $r.Samples.Count -lt 2) {throw 'Incomplete capture or timings'}
            if ($r.Stats.Process -ne $PID -or $r.Stats.Metric -ne 'FrameTime') {throw 'Incorrect stream'}
            if (@($r.Samples | Where-Object {$null -ne $_.Web -or $null -ne $_.Local}).Count) {throw 'Unexpected ping readings'}
            'PresentMon verified. Direct3D capture of selected process: {0} frames, {1:N1} seconds, {2} aligned system samples.' -f $r.Stats.Count,$r.Stats.Seconds,$r.Samples.Count
            $reopened=Import-FrameRun $r.Path
            if ($reopened.Stats.Count -ne $r.Stats.Count -or $reopened.Samples.Count -ne $r.Samples.Count) {throw 'Recording did not reopen'}
            if ($reopened.RecordedSetup.Route -ne 'Direct3D' -or $reopened.Stats.P99Ms -le 0) {throw 'Lost capture settings or percentile'}
            'Saved CSV, frame timings, test settings and local measurements reopened.'
            if ($r.DetailsUnavailable -or $reopened.RecordedSetup.Note -ne ('Hosted '+$take)) {throw 'Recording details lost'}
            $reopened | Add-Member Setup $reopened.RecordedSetup
            $pair[$take]=$reopened
        } finally { $poll.Stop(); $worker.Dispose() }
    }
    if (Test-SameRecording $pair.A $pair.B) {throw 'Unexpected duplicate record'}
    $issue=Get-PairIssue $pair.A $pair.B
    if ($issue) {throw ('Cannot compare the two recordings. '+$issue)}
    if (!(Get-DeltaNote $pair.A $pair.B).Contains('B − A')) {throw 'No result for imported pair'}
    $picture=New-GamePicture $pair.A $pair.B
    $png=Join-Path ([IO.Path]::GetTempPath()) ((New-BackupName 'Picture')+'.png')
    Save-GamePicture $picture $png
    if ((Get-Item -LiteralPath $png).Length -lt 20000) {throw 'Empty report'}
    'Two distinct real PresentMon recordings reopened, compared and exported to a PNG. Synthetic Direct3D workload only.'
} finally { $drawer.Dispose(); $w.Close() }
