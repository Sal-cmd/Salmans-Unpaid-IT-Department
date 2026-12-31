# Render the WPF controls under test only. No desktop screenshot or real PC information.
param([Parameter(Mandatory)]$Window,[ValidateSet('Home','Cod','Rivals','Drivers','FpsCod','FpsRivals')][string]$View,[ValidateSet('en','ar')][string]$Locale)
$ErrorActionPreference='Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_ENVIRONMENT -ne 'github-hosted' -or !$env:MINT_VIEWS) {return}
$folder=Join-Path $env:RUNNER_TEMP 'Mint-Views'
[void][IO.Directory]::CreateDirectory($folder)
$Window.UpdateLayout()
# Include window background, margins and the inherited RTL transform.
$hostPanel=[Windows.Media.VisualTreeHelper]::GetChild($Window,0)
$width=[int][math]::Ceiling($hostPanel.ActualWidth)
$height=[int][math]::Ceiling($hostPanel.ActualHeight)
if ($width -lt 600 -or $height -lt 370) {throw 'Invalid window bounds'}
$image=[Windows.Media.Imaging.RenderTargetBitmap]::new($width,$height,96,96,[Windows.Media.PixelFormats]::Pbgra32)
$image.Render($Window)
$encoder=[Windows.Media.Imaging.PngBitmapEncoder]::new()
$encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($image))
$dest=Join-Path $folder ($View+'-'+$Locale+'.png')
$out=[IO.File]::Open($dest,'Create','Write','None')
try { $encoder.Save($out) } finally {$out.Dispose()}
if ((Get-Item -LiteralPath $dest).Length -lt 10000) {throw 'Blank display'}
Write-Output ("Rendered {0} in {1}, {2} x {3}" -f $View,$Locale,$width,$height)
