# Called by the desktop smoke test with synthetic data.
param($ExampleA,$ExampleB,$Locale)
$ErrorActionPreference='Stop'
$here=Join-Path ([IO.Path]::GetTempPath()) ('MintCard-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($here)
try {
    $result=New-GamePicture $ExampleA $ExampleB 'Rivals' 120
    $file=Join-Path $here 'Test [1].png'
    Save-GamePicture $result $file
    if ((Get-Item -LiteralPath $file).Length -lt 20000) {throw 'Blank comparison'}
    $bytes=[IO.File]::ReadAllBytes($file)
    if ([BitConverter]::ToString($bytes,0,8) -ne '89-50-4E-47-0D-0A-1A-0A') { throw 'Invalid PNG output' }
    $blocked=$false
    try { Save-GamePicture $result $file } catch {$blocked=$true}
    if (!$blocked) {throw 'Comparison overwritten'}
    if ($result.FindName('Source').Text -ne (Get-Text 'EXAMPLE ONLY' 'مثال فقط')) {throw 'Sample label missing'}
    if ($env:GITHUB_ACTIONS -eq 'true' -and $env:RUNNER_ENVIRONMENT -eq 'github-hosted' -and $env:MINT_VIEWS) {
        $folder=Join-Path $env:RUNNER_TEMP 'Mint-Views'
        [void][IO.Directory]::CreateDirectory($folder)
        [IO.File]::Copy($file,(Join-Path $folder ('Result-'+$Locale+'.png')))
    }
    $first=Get-MintExample $false; $second=Get-MintExample $true
    foreach ($record in $first,$second) {
        $record.Source='Capture'
        $record.Stats.App='SECRET_PROCESS.exe'
        $record | Add-Member Setup ([pscustomobject]@{Family='Cod';Route='SECRET_ROUTE';Screen='SECRET_SCREEN';Target=240;Length=60;Generated=$true;Note='SECRET_NOTE'})
    }
    $comparison=New-GamePicture $first $second
    if ($comparison.FindName('Source').Text -ne 'PresentMon' -or $comparison.FindName('Game').Text -ne 'Call of Duty') {throw 'Real pair labeling'}
    function Read-CardText($Visual) {
        if ($Visual -is [Windows.Controls.TextBlock]) {$Visual.Text}
        for ($idx=0;$idx -lt [Windows.Media.VisualTreeHelper]::GetChildrenCount($Visual);$idx++) {
            Read-CardText ([Windows.Media.VisualTreeHelper]::GetChild($Visual,$idx))
        }
    }
    $caption=(Read-CardText $comparison) -join ' '
    if ($caption -match 'SECRET' -or !$caption.Contains('240') -or !$caption.Contains('P99')) {throw 'Card fields or privacy'}
    $second.Setup.Route='another'
    $blocked=$false
    try { $null=New-GamePicture $first $second } catch {$blocked=$true}
    if (!$blocked) {throw 'Mismatch exported'}
    Write-Output ('Comparison PNG, privacy, labels and overwrite protection passed in '+$Locale)
} finally {
    if ([IO.Directory]::Exists($here)) {[IO.Directory]::Delete($here,$true)}
}
