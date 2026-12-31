# This file runs outside the UI thread. Only the user-selected process ID is captured.
function Get-MintFolder([string]$Kind) {
    if ($Kind -notin 'Runs','Profiles','Tools') { throw 'Folder' }
    $base=Resolve-LocalFolder ([Environment]::GetFolderPath('LocalApplicationData'))
    foreach ($part in 'SalmanIT',$Kind) {
        $base=Join-Path $base $part
        [void][IO.Directory]::CreateDirectory($base)
        $base=Resolve-LocalFolder $base
    }
    $base
}
function Get-PresentMonBinary([switch]$AllowDownload) {
    $url='https://github.com/GameTechDev/PresentMon/releases/download/v2.6.1/PresentMon-2.6.1-x64.exe'
    $expected='809c339627136cb618b1c702a330045614d90bed42a9a4c74f0d817d8142845a'
    $dir=Get-MintFolder 'Tools'
    $file=Join-Path $dir 'PresentMon-2.6.1-x64.exe'
    if (![IO.File]::Exists($file)) {
        if (!$AllowDownload) {throw 'NoHelper'}
        $work=Join-Path $dir ([guid]::NewGuid().ToString('N')+'.tmp')
        Add-Type -AssemblyName System.Net.Http
        $client=[Net.Http.HttpClient]::new()
        try {
            $client.Timeout=[timespan]::FromSeconds(45)
            $client.MaxResponseContentBufferSize=4MB
            $bytes=$client.GetByteArrayAsync($url).GetAwaiter().GetResult()
            $new=[IO.File]::Open($work,'CreateNew','Write','None')
            try { $new.Write($bytes,0,$bytes.Length) } finally { $new.Dispose() }
            if ((Get-FileHash -LiteralPath $work -Algorithm SHA256).Hash -ne $expected) {throw 'WrongHash'}
            [IO.File]::Move($work,$file)
        } finally {
            $client.Dispose()
            if ([IO.File]::Exists($work)) {[IO.File]::Delete($work)}
        }
    }
    if ((Test-SkipItem ([IO.FileInfo]::new($file))) -or (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $expected) { throw 'WrongHash' }
    $file
}
function Get-SampleValue([string]$Class,[string]$Filter,[string]$Property,[string]$Op='Sum') {
    try {
        $values=@(Get-CimInstance -ClassName $Class -Filter $Filter -OperationTimeoutSec 2 -ErrorAction Stop | ForEach-Object { if ($null -ne $_.$Property) {[double]$_.$Property} })
        if ($values.Count) {
            $sum=$values | Measure-Object -Maximum -Sum
            return [math]::Round($sum.$Op,1)
        }
    } catch {}
}
function Start-MintProbe([string]$Endpoint) {
    if (!$Endpoint) {return}
    try {
        $sender=[Net.NetworkInformation.Ping]::new()
        $job=$sender.SendPingAsync([Net.IPAddress]::Parse($Endpoint),750)
        return @{Sender=$sender;Job=$job}
    } catch { if ($sender) {$sender.Dispose()} }
}
function Complete-MintProbe($Pending) {
    if (!$Pending) {return}
    try {
        $reply=$Pending.Job.GetAwaiter().GetResult()
        if ($reply.Status -eq 'Success') {return [int]$reply.RoundtripTime}
    } catch {} finally { $Pending.Sender.Dispose() }
    return -1
}
function Get-RunSample([int]$GameId,[string]$Router,[bool]$Ping) {
    $tick=[Diagnostics.Stopwatch]::GetTimestamp()
    if ($Ping) { $a=Start-MintProbe $Router; $b=Start-MintProbe '1.1.1.1' }
    $cpu=Get-SampleValue 'Win32_PerfFormattedData_PerfOS_Processor' "Name='_Total'" PercentProcessorTime
    $disk=Get-SampleValue 'Win32_PerfFormattedData_PerfDisk_PhysicalDisk' "Name='_Total'" DiskBytesPersec
    $gpu=Get-SampleValue 'Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine' "Name LIKE 'pid_$($GameId)[_]%engtype[_]3D%'" UtilizationPercentage Maximum
    $mem=Get-SampleValue 'Win32_PerfFormattedData_GPUPerformanceCounters_GPUProcessMemory' "Name LIKE 'pid_$($GameId)[_]%'" DedicatedUsage
    $local=$null;$net=$null
    if ($Ping) { $local=Complete-MintProbe $a; $net=Complete-MintProbe $b }
    if ($null -ne $mem) {$mem=[math]::Round($mem/1MB)}
    if ($null -ne $disk) {$disk=[math]::Round($disk/1MB,1)}
    [pscustomobject]@{Tick=$tick;Cpu=$cpu;Gpu=$gpu;Vram=$mem;Disk=$disk;Local=$local;Web=$net}
}
# Both the Record button and the Windows integration test call these same boundaries.
function Start-MintRecorder($Request,$ProgressData,[ValidateSet('en','ar')][string]$Locale) {
    $space=$pipe=$null
    try {
        $ProgressData.Phase='Init'
        $space=[Management.Automation.Runspaces.RunspaceFactory]::CreateRunspace()
        $space.ApartmentState='STA'
        $space.ThreadOptions='ReuseThread'
        $space.Open()
        $pipe=[Management.Automation.PowerShell]::Create()
        $pipe.Runspace=$space
        [void]$pipe.AddCommand((Join-Path $PSScriptRoot 'GameRecorder.ps1')).AddParameter('Request',$Request).AddParameter('ProgressData',$ProgressData).AddParameter('Locale',$Locale)
        $task=$pipe.BeginInvoke()
        [pscustomobject]@{Pipe=$pipe;Space=$space;Task=$task}
    } catch {
        if ($pipe) {$pipe.Dispose()}
        if ($space) {$space.Dispose()}
        throw
    }
}
function Receive-MintRecorder($Worker) {
    $rows=@($Worker.Pipe.EndInvoke($Worker.Task))
    if ($Worker.Pipe.Streams.Error.Count) {throw $Worker.Pipe.Streams.Error[0].Exception}
    if ($rows.Count -ne 1 -or !$rows[0].Stats) {throw 'RecorderResult'}
    $rows[0]
}
function Close-MintRecorder($Worker) {
    if (!$Worker) {return}
    try {$Worker.Pipe.Dispose()} finally {$Worker.Space.Dispose()}
}
function Test-MintTarget([int]$GameId,[string]$Name) {
    if ($GameId -le 0 -or !$Name -or (Get-GameFamily $Name) -eq 'Launcher') {return $false}
    try {
        $proc=Get-Process -Id $GameId -ErrorAction Stop
        return ($proc.ProcessName -eq $Name -and $proc.SessionId -eq [Diagnostics.Process]::GetCurrentProcess().SessionId)
    } catch {return $false}
}
function Get-MintOutputIssue($ExitCode,[bool]$HasOutput,[bool]$TargetRunning) {
    if (!$TargetRunning -and (!$HasOutput -or $ExitCode -ne 0)) {return 'BadTarget'}
    if ($null -ne $ExitCode -and $ExitCode -ne 0) {return 'HelperExit'}
    if (!$HasOutput) {return 'NoOutput'}
    ''
}


function Invoke-MintCapture($Request,$ProgressData) {
    $ProgressData.Phase='Check'
    $idNumber=[int]$Request.GameId
    $seconds=[int]$Request.Length
    if ($seconds -notin 30,60,120 -or !(Test-MintTarget $idNumber $Request.Name)) {throw 'BadTarget'}
    if (![Environment]::Is64BitOperatingSystem) {throw 'Need64'}
    $ProgressData.Phase='Get'
    $folder=Get-MintFolder 'Runs'
    $path=Join-Path $folder ((New-BackupName 'Frames')+'.csv')
    try {$tool=Get-PresentMonBinary -AllowDownload}
    catch { if ($_.Exception.Message -match 'WrongHash') { throw 'WrongHash' }; throw 'Download' }
    $router=''
    if ($Request.Ping) { $router=Get-LocalGateway }
    $ProgressData.Phase='Launch'
    if (!(Test-MintTarget $idNumber $Request.Name)) {throw 'BadTarget'}
    $session='Mint-'+[guid]::NewGuid().ToString('N')
    $delay=10
    $arguments='--process_id '+$idNumber+' --v2_metrics --qpc_time --no_track_input --no_console_stats --terminate_after_timed --terminate_on_proc_exit --timed '+$seconds+' --session_name '+$session+' --output_file "'+$path+'"'
    if (!$Request.Detailed) { $arguments+=' --no_track_display --no_track_gpu' }
    $arguments+=' --delay '+$delay
    $guard=[IO.File]::Open($tool,'Open','Read','Read')
    try {
        $null=Get-PresentMonBinary
        $launch=@{FilePath=$tool; ArgumentList=$arguments; WorkingDirectory=[IO.Path]::GetDirectoryName($tool); PassThru=$true; WindowStyle='Minimized'; ErrorAction='Stop'}
        if (![Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { $launch.Verb='RunAs' }
        try { $app=Start-Process @launch } catch {throw 'Launch'}
        $clock=[Diagnostics.Stopwatch]::StartNew()
        $ProgressData.Start=[datetime]::UtcNow
        $ProgressData.Phase='Run'
        $samples=[Collections.Generic.List[object]]::new()
        $next=[math]::Max(0,$delay-1)
        while (!$app.WaitForExit(130)) {
            if ($clock.Elapsed.TotalSeconds -gt ($seconds+$delay+45)) {throw 'CaptureTimeout'}
            if ($clock.Elapsed.TotalSeconds -lt $next) {continue}
            $next=$clock.Elapsed.TotalSeconds+1.0
            $samples.Add((Get-RunSample $idNumber $router $Request.Ping))
        }
        $app.WaitForExit()
        $ProgressData.Exit=$app.ExitCode
        $ProgressData.File=$path
        $issue=Get-MintOutputIssue $app.ExitCode ([IO.File]::Exists($path)) (Test-MintTarget $idNumber $Request.Name)
        if ($issue) {throw $issue}
        $ProgressData.Phase='Read'
        try {
            if ([IO.FileInfo]::new($path).Length -eq 0) {throw 'NoOutput'}
            $stats=[Mint12.Frames]::Read($path,$idNumber)
        } catch {
            if (!(Test-MintTarget $idNumber $Request.Name)) {throw 'BadTarget'}
            throw
        }
        if ($stats.FirstQpc -gt 0) {
            $sync=@(foreach ($s in $samples) {
                $sec=($s.Tick-$stats.FirstQpc)/[double][Diagnostics.Stopwatch]::Frequency
                if ($sec -ge -0.5 -and $sec -le $stats.Seconds+0.5) {
                    $s | Add-Member -NotePropertyName At -NotePropertyValue ([math]::Round($sec,2))
                    $s
                }
            })
        } else { $sync=@() }
        $didSave=$true
        if ($sync.Count -or $Request.Plan) { $didSave=Save-RunDetails $path $stats $sync $Request.Plan }
        [pscustomobject]@{Stats=$stats;Samples=$sync;Path=$path;Source='Capture';DetailsUnavailable=(!$didSave)}
    } finally { $guard.Dispose(); if ($app) {$app.Dispose()} }
}

function Save-RunDetails([string]$File,$Stats,$Samples,$Plan) {
    try {
        $meta=[IO.Path]::ChangeExtension($File,'.mint.json')
        $envelope=[pscustomobject]@{Schema=2;Samples=$Samples;Setup=$Plan;Frames=$Stats.Count;FileHash=(Get-FileHash -LiteralPath $File -Algorithm SHA256 -ErrorAction Stop).Hash}
        $null=Write-NewText $meta (ConvertTo-Json -InputObject $envelope -Depth 5 -Compress)
        return $true
    } catch {
        # Frame data is still usable in memory even if a matching settings file cannot be created.
        return $false
    }
}
