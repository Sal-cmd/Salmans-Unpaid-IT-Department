#requires -Version 5.1
# Run on Windows in a regular account. All test files stay inside one new temp directory.
$ErrorActionPreference = 'Stop'
$base = Split-Path $PSScriptRoot -Parent
$src = Join-Path $base 'src'

function Assert-Condition([bool]$Pass, [string]$Explanation) {
    if (!$Pass) { throw $Explanation }
}
function Assert-Rejected([scriptblock]$Attempt,[string]$Explanation) {
    $rejected = $false
    try { $null = & $Attempt } catch { $rejected = $true }
    Assert-Condition $rejected $Explanation
}

foreach ($file in (Get-ChildItem -LiteralPath $src -Filter '*.ps1')) {
    $tokens = $null
    $errors = $null
    [void][Management.Automation.Language.Parser]::ParseFile($file.FullName,[ref]$tokens,[ref]$errors)
    if ($errors.Count) { throw ($errors -join [Environment]::NewLine) }
}
foreach ($form in (Get-ChildItem -LiteralPath $src -Filter '*.xaml')) {
    [xml]$xml=Get-Content -LiteralPath $form.FullName -Encoding UTF8 -Raw
    $nested=$xml.SelectNodes('//*[@Name and ancestor::*[local-name()="ControlTemplate" or local-name()="DataTemplate"]]')
    Assert-Condition ($nested.Count -eq 0) ('Template controls need x:Name, outside the window name scope in '+$form.Name)
}
$catalog = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $src 'catalog.json') | ConvertFrom-Json
Assert-Condition (@($catalog.tools.id | Sort-Object -Unique).Count -eq 18) 'Expected 18 different tools.'
foreach ($filename in @('START-HERE.cmd')) {
    $text = Get-Content -Raw -LiteralPath (Join-Path $base $filename)
    Assert-Condition ($text.Contains('src\HelpDesk.ps1')) 'Launcher entry point missing.'
}
$engine = Join-Path $src 'Tools.ps1' 
$launcher = Join-Path $src 'HelpDesk.ps1'
. $engine -Task functions -Language en
foreach ($item in $catalog.tools) {
    foreach ($locale in @('ar','en')) {
        foreach ($field in @('nav','title','scope','desc','tip','action','after','helpText')) {
            Assert-Condition (![string]::IsNullOrWhiteSpace($item.$field.$locale)) ('Translation missing for ' + $item.id)
        }
    }
}
Assert-Rejected { & $launcher -Tool 'bogus' } 'Unexpected command accepted.'
Assert-Rejected { & $engine -Task 'bogus' } 'Unexpected worker task accepted.'
Assert-Condition (@(Get-AppList).Count -eq 5) 'App list changed.'
Assert-Condition ((Get-Text 'Hello' 'مرحبا') -eq 'Hello') 'Wrong language.'
$Language = 'ar'
Assert-Condition ((Get-Text 'Hello' 'مرحبا') -eq 'مرحبا') 'Arabic lookup failed.'
$Language = 'en'
$stats = Measure-Pings @(6,8,-1,10,12)
Assert-Condition ($stats.Received -eq 4 -and $stats.Lost -eq 1 -and $stats.Average -eq 9 -and $stats.Variation -eq 2) 'Ping summary is wrong.'
$none = Measure-Pings @(-1,-1)
Assert-Condition ($none.Received -eq 0 -and $none.Lost -eq 2) 'No-response handling failed.'
Assert-Condition ((Measure-Pings @(0,0,0)).Received -eq 3) 'A sub-millisecond reply was counted as lost.'
Assert-Condition (Test-WithinFolder 'C:\Example\Save\A' 'C:\example\save') 'Containment missed.'
Assert-Condition (!(Test-WithinFolder 'C:\Example\Saves' 'C:\Example\Save')) 'Sibling mistaken for descendant.'
Assert-Condition (!(Test-WithinFolder 'C:\a\b\..\c' 'C:\a\b')) 'Unnormalized path.'
# Mock boundary functions inside this child scope. No dialogs or system tools run.
& {
    function Confirm-Task { return $false }
    function Pick-Folder { return $null }
    function Select-Apps { return }
    function Start-Process { throw 'A cancelled action tried to start a program.' }
    foreach ($action in @('Invoke-Repair','Invoke-Cleanup','Install-GameApps','Export-Drivers','Invoke-SaveGuard','Show-Storage','Write-PCReport')) {
        Assert-Condition ((& $action) -eq (Show-Cancelled)) ('Cancellation failed for ' + $action)
    }
}
$demo = Join-Path ([IO.Path]::GetTempPath()) ('SalmanIT-Test-' + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($demo)
try {
    $from = Join-Path $demo 'steamapps\common\Test Game'
    $to = Join-Path $demo 'backup'
    $sub = Join-Path $from 'slot [1]'
    [void][IO.Directory]::CreateDirectory($sub)
    [void][IO.Directory]::CreateDirectory($to)
    $one = Join-Path $sub 'حفظ.sav'
    $two = Join-Path $from 'settings.txt'
    Write-NewText $one 'some game progress'
    Write-NewText $two 'setup'
    Assert-Rejected { Write-NewText $one 'another value' } 'Overwriting an existing file was allowed.'
    Assert-Rejected { Get-SavePlan $from $sub } 'Backup into source directory was allowed.'
    Assert-Rejected { Get-SavePlan $from $from } 'Same destination accepted.'
    Assert-Rejected { Get-SavePlan $to $from } 'Empty folder accepted.'
    $measured = Measure-Storage $demo
    Assert-Condition ($measured.Files -eq 2 -and $measured.Total -eq 23 -and $measured.Largest[0].Size -eq 18) 'Storage size calculation failed.'
    Assert-Condition ($measured.Steam['Test Game'] -eq 23) 'Steam library detection failed.'
    Assert-Condition ((Measure-Storage $demo -Limit 1).Partial) 'Bounded scan did not report a partial result.'
    $plan = Get-SavePlan $from $to
    $copy = Copy-SavePlan $plan
    $check = Join-Path $copy 'files\slot [1]\حفظ.sav'
    Assert-Condition ([IO.File]::ReadAllText($check) -eq 'some game progress') 'Unicode path copy failed.'
    Assert-Condition (@(Get-Content -LiteralPath (Join-Path $copy 'SHA256.txt') -Encoding UTF8).Count -eq 2) 'Missing checksum records.'
    $second = Copy-SavePlan $plan
    Assert-Condition ($second -ne $copy) 'Backup names must be unique.'
    [IO.File]::AppendAllText($two,' changed')
    Assert-Rejected { Copy-SavePlan $plan } 'A changed source was silently accepted.'
    Assert-Condition (@(Get-ChildItem -LiteralPath $to -Directory -Filter '*.partial').Count -eq 1) 'Incomplete backup not clearly marked.'
    Assert-Condition ([IO.File]::ReadAllText((Join-Path $copy 'files\settings.txt')) -eq 'setup') 'An earlier backup changed.'
} finally {
    # Clean only our generated test fixture.
    if ([IO.Directory]::Exists($demo)) { [IO.Directory]::Delete($demo,$true) }
}
& (Join-Path $PSScriptRoot 'Profiles.ps1')
& (Join-Path $PSScriptRoot 'Recorder.ps1')
& (Join-Path $PSScriptRoot 'Drivers.ps1')
& (Join-Path $PSScriptRoot 'Features.ps1')
& (Join-Path $PSScriptRoot 'DeviceSources.ps1')
$viewErrors=@()
foreach ($locale in @('en','ar')) {
    foreach ($view in 'GamingWindow.ps1','DriverManager.ps1') {
        try { & (Join-Path $src $view) -Language $locale -TestUI }
        catch { $viewErrors+=($view+' '+$locale+' '+$_.Exception.GetBaseException().Message+' '+$_.ScriptStackTrace) }
    }
}
try { & $launcher -Tool menu -Language en -TestUI }
catch { $viewErrors+=('Menu '+$_.Exception.GetBaseException().Message+' '+$_.ScriptStackTrace) }
& (Join-Path $PSScriptRoot 'Gaming.ps1')
if ($viewErrors.Count) {
    $viewErrors | ForEach-Object {Write-Output $_}
    throw 'One or more Windows layout checks failed. See the view names above.'
}
'All offline Windows checks passed.'
