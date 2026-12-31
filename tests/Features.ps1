#requires -Version 5.1
$ErrorActionPreference='Stop'
$src=Join-Path (Split-Path $PSScriptRoot -Parent) 'src'
. (Join-Path $src 'Tools.ps1') -Task functions -Language en
. (Join-Path $src 'Invoice.ps1')
function Verify-Feature([bool]$Ok,[string]$Why) { if (!$Ok) { throw $Why } }
$state=@{Lang='en'}
function Get-UiText([string]$en,[string]$ar) { if ($state.Lang -eq 'ar') { return $ar }; return $en }
$sample=@{AvailableGB=7; MemoryGB=32; FreeGB=19; TotalGB=512; Restart=$false; Drives=@('Healthy')
    Cpu='Sample processor'; Rates=@(60,165); Windows='Windows 11 · 26000'; Cards=@('Example graphics · 32.0.15.7000')
    OnBattery=$true; Busy=@([pscustomobject]@{Name='SECRET';MB=384}); SerialNumber='SECRET'
    Name='SECRET'; Address='10.1.1.2'; History='C:\Users\SECRET\file' }
$before=[pscustomobject]@{Schema=1;Time='2026-01-01 00:01:00';Windows=@('Build 1');Apps=@('Notes 1.0','Game');Updates=@('KB123');Drivers=@('Audio 1')}
$after=[pscustomobject]@{Schema=1;Time='2026-01-02 00:01:00';Windows=@('Build 2');Apps=@('Game','Notes 2.0');Updates=$null;Drivers=@('Audio 1')}
foreach ($locale in 'en','ar') {
    $Language=$state.Lang=$locale
    $health=@(Get-CheckCards $sample)
    $ready=@(Get-CheckCards $sample -Gaming)
    Verify-Feature ($health.Count -eq 4 -and ($health.Level -join ' ') -eq 'good check good good') 'PC health'
    Verify-Feature ($ready.Count -eq 6 -and $ready[0].Value -eq '60 / 165 Hz' -and $ready[4].Level -eq 'check') 'Gaming readiness'
    $missing=@(Get-CheckCards @{Drives=@();Rates=@();Busy=@()} -Gaming)
    Verify-Feature (@($missing | Where-Object { $_.Level -ne 'unknown' }).Count -eq 0) 'Unavailable data must never look healthy.'
    $bad=$sample.Clone()
    $bad.FreeGB=1; $bad.AvailableGB=0; $bad.Restart=$true; $bad.Drives=@('Healthy','Unhealthy')
    Verify-Feature (((Get-CheckCards $bad).Level -join ' ') -eq 'urgent urgent check urgent') 'Urgent cards'
    $text=New-SupportText $sample
    Verify-Feature ($text.Contains('Sample processor') -and $text.Contains('Example graphics') -and $text.Contains('26000') -and $text -notmatch 'SECRET|10\.1\.1\.2|Users') 'Share report field whitelist'
    $bad.Cpu="SECRET"+[Environment]::NewLine+'another line'
    Verify-Feature ((New-SupportText $bad) -notmatch 'SECRET') 'Multiline report field'
    $bad.Cpu='Example CPU @ 2.60GHz'
    $bad.Cards=@('SECRET@example.org','10.2.3.4', 'C:\Users\SECRET\file','Example graphics · 32.0.15.7000')
    $bad.Rates=@(144,'SECRET',-1)
    $report=New-SupportText $bad
    Verify-Feature ($report.Contains('Example CPU') -and $report.Contains('2.60GHz') -and $report.Contains('32.0.15.7000') -and $report.Contains('144 Hz') -and $report -notmatch 'SECRET|10\.2\.3\.4|Users') 'Report hardware and contact filtering'
    $diff=(Compare-Inventory $before $after) -join ' '
    Verify-Feature ($diff -match 'Notes 1.0' -and $diff -match 'Notes 2.0' -and $diff -notmatch 'KB123|Audio 1|Game') 'Diff or missing input handling'
    $track=New-PingTrack 'test'
    foreach ($ms in 0,12,-1,8,10) { Add-PingReading $track $ms }
    Verify-Feature ($track.Lost -eq 1 -and $track.Peak -eq 12 -and $track.Sum -eq 30 -and $track.Pairs -eq 2 -and $track.Delta -eq 14) 'Drop and jitter handling'
    foreach ($ms in 1..65) { Add-PingReading $track $ms }
    Verify-Feature ($track.Recent.Count -eq 60 -and $track.Count -eq 70 -and $track.Recent.Peek() -eq 6) 'Rolling samples'
    $track=New-PingTrack 'test'
    Add-PingReading $track -1
    Verify-Feature ((Get-TrackText $track).Contains('1/1')) 'All probes unanswered'
    $replies=@(1..5 | ForEach-Object { Get-ReviewReply $_ } | Sort-Object -Unique)
    Verify-Feature ($replies.Count -eq 5 -and (Get-ReviewReply 4).Length -gt 20) 'Each rating needs a reply.'
    $ticket=New-Ticket
    $ticket=Add-TicketEntry $ticket 'check'
    $ticket=Add-TicketEntry $ticket 'check'
    Verify-Feature ($ticket.Services.Count -eq 1) 'Duplicate receipt item'
    $ticket.Coffee=$true; $ticket.Stars=5
    $next=Add-TicketEntry $ticket 'ready'
    Verify-Feature (!$next.Coffee -and !$next.Stars -and $next.Services[0] -eq 'ready') 'Coffee should close the previous ticket.'
}
# Test local history with a temporary directory. Replace providers and dialogs only in this scope.
& {
    $tmp=Join-Path ([IO.Path]::GetTempPath()) ('Salman-Snapshot-'+[guid]::NewGuid().ToString('N'))
    $Language='en'; $AsUI=$true
    function Get-HistoryFolder { $tmp }
    function Resolve-LocalFolder([string]$Path) { $Path }
    function Get-Inventory { if ([IO.Directory]::Exists($tmp)) { return $after }; return $before }
    function Confirm-Task { return $false }
    Verify-Feature (((Invoke-Changes) -eq (Show-Cancelled)) -and ![IO.Directory]::Exists($tmp)) 'Cancelled snapshot wrote data.'
    function Confirm-Task { return $true }
    try {
        $null=Invoke-Changes
        $files=@(Get-ChildItem -LiteralPath $tmp -File)
        Verify-Feature ($files.Count -eq 1) 'First snapshot'
        $original=[IO.File]::ReadAllText($files[0].FullName)
        $list=@(Invoke-Changes)
        Verify-Feature ($list[-1].Kind -eq 'Inventory' -and ($list -join ' ').Contains('Notes 2.0')) 'Comparison without overwriting'
        $null=Save-Inventory $list[-1].Snapshot $tmp
        Verify-Feature (@(Get-ChildItem -LiteralPath $tmp -File).Count -eq 2 -and [IO.File]::ReadAllText($files[0].FullName) -eq $original) 'Older snapshots must remain intact.'
    } finally { if ([IO.Directory]::Exists($tmp)) { [IO.Directory]::Delete($tmp,$true) } }
}
'v1.2.0-beta.1 checks passed in both languages. No network probes or Windows changes.'
