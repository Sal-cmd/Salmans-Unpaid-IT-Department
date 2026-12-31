#requires -Version 5.1
# Unsafe or stale requests must stop before network access, file creation and UAC.
$ErrorActionPreference='Stop'
$src=Join-Path (Split-Path $PSScriptRoot -Parent) 'src'
. (Join-Path $src 'Tools.ps1') -Task functions
. (Join-Path $src 'Gaming.ps1')
function Assert-Recording($Ok,$Why) {if (!$Ok) {throw $Why}}
foreach ($locale in 'en','ar') {
    foreach ($request in @(
        @{GameId=0;Name='cod26-cod';Length=60}
        @{GameId=$PID;Name='Marvel-Win64-Shipping';Length=60}
        @{GameId=$PID;Name=(Get-Process -Id $PID).ProcessName;Length=4}
    )) {
        $tracker=[hashtable]::Synchronized(@{})
        $worker=Start-MintRecorder $request $tracker $locale
        try {
            Assert-Recording ($worker.Task.AsyncWaitHandle.WaitOne(20000)) 'Startup timed out'
            $message=''
            try {$null=Receive-MintRecorder $worker}
            catch {$message=$_.Exception.GetBaseException().Message}
            Assert-Recording ($message -match 'BadTarget' -and $tracker.Phase -eq 'Check') ("Record worker did not reach target validation in $locale. "+$message)
        } finally {Close-MintRecorder $worker}
    }
}
Assert-Recording (Test-MintTarget $PID (Get-Process -Id $PID).ProcessName) 'Cannot identify same-session process'
Assert-Recording (!(Test-MintTarget $PID 'Steam')) 'Launcher accepted'
Assert-Recording ((Get-MintOutputIssue 2 $true $true) -eq 'HelperExit') 'Helper failure ignored'
Assert-Recording ((Get-MintOutputIssue 0 $false $true) -eq 'NoOutput') 'Missing CSV ignored'
Assert-Recording ((Get-MintOutputIssue 0 $false $false) -eq 'BadTarget') 'Closed target ignored'
Assert-Recording (!(Get-MintOutputIssue 0 $true $false)) 'Discarded completed file'
Assert-Recording (!(Get-MintOutputIssue 0 $true $true)) 'Good capture rejected'
Initialize-Frames
$file=[IO.Path]::GetTempFileName()
try {
    $header="Application,ProcessID,FrameTime"+[Environment]::NewLine
    $line="cod26-cod.exe,104,10"+[Environment]::NewLine
    $wrong="Launcher.exe,100,2"+[Environment]::NewLine
    $cases=@{
        NoMatch=($header+($wrong*200))
        TooFewFrames=($header+($line*29)+($wrong*200))
        NoFrames=$header
        Header="Application,FrameTime"
    }
    foreach ($key in $cases.Keys) {
        [IO.File]::WriteAllText($file,$cases[$key])
        $message=''
        try {$null=[Mint12.Frames]::Read($file,104)} catch {$message=$_.Exception.GetBaseException().Message}
        Assert-Recording ($message -eq $key) ('Unexpected diagnosis '+$message+' for '+$key)
    }
    [IO.File]::WriteAllText($file,$header+($wrong*6000)+($line*3000))
    $r=[Mint12.Frames]::Read($file,104)
    Assert-Recording ($r.Process -eq 104 -and $r.Average -eq 100 -and $r.Count -eq 3000 -and $r.Seconds -eq 30) 'Selected PID lost to faster process'
} finally {[IO.File]::Delete($file)}
'Record button startup, invalid requests, failure reasons and exact process isolation passed.'
