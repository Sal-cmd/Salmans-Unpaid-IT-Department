#requires -Version 5.1
[CmdletBinding()]
param(
    [string]$Tool=$env:SALMAN_TOOL,
    [string]$Language=$env:SALMAN_LANG,
    [switch]$TestUI
)
$ErrorActionPreference = 'Stop'
if ($Tool -in @('en','ar')) { $Language = $Tool; $Tool = 'menu' }
if (!$Language) { $Language = 'en' }
if ($Language -notin @('ar','en')) { throw 'Use en or ar for the language.' }
if (!$Tool) { $Tool = 'menu' }
$catalog = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'catalog.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$engine = Join-Path $PSScriptRoot 'Tools.ps1'
$known = @($catalog.tools.id)
if ($Tool -ne 'menu') {
    if ($Tool -notin $known) { throw ('START-HERE.cmd   [' + ($known -join ' | ') + ']   [en | ar]') }
    # Direct CLI commands use the same confirmation dialogs as the window.
    & $engine -Task $Tool -Language $Language
    return
}

. $engine -Task functions -Language $Language
. (Join-Path $PSScriptRoot 'Invoice.ps1')
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
[xml]$layout = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Window.xaml') -Encoding UTF8 -Raw
$reader = [Xml.XmlNodeReader]::new($layout)
try { $window = [Windows.Markup.XamlReader]::Load($reader) } finally { $reader.Dispose() }
$desktop = [Windows.SystemParameters]::WorkArea
$window.Height = [Math]::Min($window.Height, $desktop.Height)
$window.Width = [Math]::Min($window.Width, $desktop.Width)
$ui = @{}
foreach ($element in @('Find','FindHint','NotFound','ToolScroll','IntroCard','SpotIcon','Art','Shortcuts','QuickGame','QuickDriver','StepScroll','StepCards','Lang','Invoice','Guide','CardScroll','CardList','Extra','Brand','Tagline','ToolNav','Scope','Heading','Description','Run','Status','PanelLabel','Busy','Output','CopyResult','ShowTips','More','CommandBox','Command','CopyCommand')) {
    $ui[$element] = $window.FindName($element)
    if ($null -eq $ui[$element]) { throw ('Missing control ' + $element) }
}
$state = @{
    Ticket=(New-Ticket); Cards=@{}; CanShare=$false; PendingSnapshot=$null
    Lang=$Language; Current=$catalog.tools[0]; Running=$false; Buttons=@{}
    Job=$null; Pipe=$null; Space=$null; Watch=$null; Results=@{}; LastLang=@{}
}
$sectionStyle = @{ Ink='#63E5C2'; Tint='#15333A' }
$shapes=@{
    check='M2,4 H22 V17 H2 Z M8,21 H16 M12,17 V21 M6,11 L10,11 12,7 14,13 16,10 H18'
    gaming='M6,6 H18 Q21,6 22,13 L23,17 Q23,22 19,20 L15,16 H9 L5,20 Q1,22 1,17 L2,13 Q3,6 6,6 M5,11 H10 M7.5,8.5 V13.5 M16,12 H16.4 M19,9 H19.4'
    ping='M1,8 Q12,-1 23,8 M4,12 Q12,5 20,12 M8,16 Q12,12 16,16 M11.6,20 H12.4'
    crashes='M12,2 L23,21 H1 Z M12,9 V14 M12,17 V17.5'
    report='M5,2 H14 L20,8 V22 H5 Z M14,2 V8 H20 M9,12 H16 M9,16 H14'
    health='M12,21 C5,16 -2,10 3,5 Q7,1 12,6 Q17,1 21,5 C26,10 19,16 12,21 M6,11 H9 L11,8 13,14 15,11 H18'
    ready='M3,18 A10,10 0 1 1 21,18 M12,15 L17,8 M9,19 H15 M12,5 V7'
    live='M1,12 H6 L9,3 14,21 17,12 H23'
    changes='M3,8 L7,4 M3,8 L7,12 M3,8 H19 M21,16 L17,12 M21,16 L17,20 M21,16 H5'
    share='M2,3 L22,12 2,21 6,12 Z M6,12 H16'
    clean='M6,11 L16,3 21,9 11,19 H6 L2,15 Z M6,11 L13,17 M10,21 H22'
    storage='M2,5 H10 L13,8 H22 V20 H2 Z M2,10 H22'
    startup='M12,2 V12 M7,5 A9,9 0 1 0 17,5'
    repair='M15,4 A6,6 0 0 0 10,11 L2,19 5,22 13,14 A6,6 0 0 0 21,7 L17,11 13,7 17,3 Z'
    apps='M3,3 H10 V10 H3 Z M14,3 H21 V10 H14 Z M3,14 H10 V21 H3 Z M14,17.5 H21 M17.5,14 V21'
    drivers='M5,5 H19 V19 H5 Z M9,9 H15 V15 H9 Z M9,2 V5 M15,2 V5 M2,9 H5 M2,15 H5 M9,19 V22 M15,19 V22 M19,9 H22 M19,15 H22'
    driverbackup='M12,2 L21,6 V12 Q21,18 12,22 Q3,18 3,12 V6 Z M8,12 L11,15 16,9'
    saves='M3,3 H17 L21,7 V21 H3 Z M7,3 V10 H16 V3 M7,21 V14 H17 V21'
}
function Update-Filter {
    $q=$ui.Find.Text.Trim()
    $ui.FindHint.Visibility=if ($q) {'Collapsed'} else {'Visible'}
    $groups=@{}
    foreach ($entry in $catalog.tools) {
        $words=($entry.nav.en,$entry.nav.ar,$entry.title.en,$entry.title.ar,$entry.id -join ' ')
        if ($entry.id -eq 'gaming') { $words+=' COD MW4 Modern Warfare 4 Call of Duty Marvel Rivals FPS gaming 1080p 1440p 2K 4K مارفل كود' }
        if ($entry.id -eq 'drivers') { $words+=' bluetooth audio Wi-Fi network wifi ethernet صوت بلوتوث واي فاي' }
        $match=(!$q -or $words.IndexOf($q,[StringComparison]::OrdinalIgnoreCase) -ge 0)
        if ($match) {$groups[[int]$entry.group]=$true}
        $state.Buttons[$entry.id].Visibility=if ($match) {'Visible'} else {'Collapsed'}
    }
    foreach ($band in $ui.ToolNav.Children) {
        if ($band -is [Windows.Controls.Border]) {
            $band.Visibility=if ($groups.ContainsKey([int]$band.Tag)) {'Visible'} else {'Collapsed'}
        }
    }
    $ui.NotFound.Visibility=if ($groups.Count) {'Collapsed'} else {'Visible'}
    $ui.ToolScroll.ScrollToHome()
}
function Fit-Shell {
    $short=($window.ActualHeight -gt 0 -and $window.ActualHeight -lt 680)
    $ui.Art.Visibility=if ($short -or $window.ActualWidth -lt 955) {'Collapsed'} else {'Visible'}
    $ui.Shortcuts.Visibility=if (!$short -and $state.Current.id -eq 'check') {'Visible'} else {'Collapsed'}
    $ui.Heading.FontSize=if ($short) {22} else {28}
    $ui.Description.FontSize=if ($short) {13} else {15}
    $ui.Description.LineHeight=if ($short) {18} else {22}
    $ui.IntroCard.Padding=if ($short) {'14,8'} else {'21,17'}
}
function Add-StepCard($Number,$Caption,$Body) {
    $tile=[Windows.Controls.Border]::new()
    $tile.Background='#152635';$tile.CornerRadius='10';$tile.Padding='14,12';$tile.Margin='0,0,0,9'
    $row=[Windows.Controls.DockPanel]::new()
    $mark=[Windows.Controls.Border]::new()
    $mark.Background='#1A4342';$mark.CornerRadius='9';$mark.Width=$mark.Height=33
    $mark.VerticalAlignment='Top';$mark.Margin='0,0,13,0'
    $num=[Windows.Controls.TextBlock]::new()
    $num.Text=('{0:00}' -f $Number);$num.Foreground='#86F1D3';$num.FontWeight='Bold'
    $num.HorizontalAlignment='Center';$num.VerticalAlignment='Center'
    $mark.Child=$num
    [void]$row.Children.Add($mark)
    $box=[Windows.Controls.StackPanel]::new()
    foreach ($line in @($Caption,$Body)) {
        $txt=[Windows.Controls.TextBlock]::new()
        $txt.Text=$line; $txt.TextWrapping='Wrap'; $txt.FontSize=14
        if ($line -eq $Caption) {$txt.FontWeight='SemiBold';$txt.Foreground='#ECF4FF'}
        else {$txt.LineHeight=21;$txt.Margin='0,4,0,0';$txt.Foreground='#B9CCDD'}
        if ($Number -eq 2 -and $line -eq $Body -and $state.Current.id -eq 'gaming') {
            $txt.Inlines.Clear()
            $parts=[regex]::Split($line,'(Game test|اختبار اللعب|Alt \+ Tab|Refresh|تحديث|Record A|سجّل A)')
            for ($i=0; $i -lt $parts.Length; $i++) {
                $part=[Windows.Documents.Run]::new($parts[$i])
                if ($i % 2) {
                    $part.Foreground='#69E6C4'
                    $part.FontWeight='Bold'
                    if ($parts[$i] -eq 'Alt + Tab') {$part.FlowDirection='LeftToRight'}
                }
                [void]$txt.Inlines.Add($part)
            }
        }
        [void]$box.Children.Add($txt)
    }
    [void]$row.Children.Add($box);$tile.Child=$row
    [void]$ui.StepCards.Children.Add($tile)
}
$timer = [Windows.Threading.DispatcherTimer]::new()
$timer.Interval = [TimeSpan]::FromMilliseconds(220)

function Get-UiText([string]$en,[string]$ar) {
    if ($state.Lang -eq 'ar') { return $ar }
    return $en
}

function Set-CommandLabel {
    if ($ui.CommandBox.Visibility -eq 'Visible') {
        $ui.More.Content = Get-UiText '−  Hide command' '−  إخفاء الأمر'
    } else {
        $ui.More.Content = Get-UiText '+  Terminal command (optional)' '+  أمر الطرفية (اختياري)'
    }
}

function Reset-Panel {
    $ui.StepScroll.Visibility='Collapsed'
    $ui.Status.ToolTip=$null
    $ui.Extra.Visibility='Collapsed'
    $ui.CardScroll.Visibility='Collapsed'
    $ui.Output.Visibility='Visible'
    $ui.CopyResult.Content=Get-UiText 'Copy results' 'نسخ النتائج'
}

function Set-Result([string]$Text) {
    Reset-Panel
    $id=$state.Current.id
    if ($state.Cards.ContainsKey($id)) {
        $ui.CardList.ItemsSource=$state.Cards[$id]
        $ui.Output.Visibility='Collapsed'
        $ui.CardScroll.Visibility='Visible'
        $ui.CardScroll.ScrollToHome()
    } elseif ($id -eq 'share' -and $state.CanShare) {
        $ui.CopyResult.Content=Get-UiText 'Copy report' 'انسخ التقرير'
        $ui.Extra.Content=Get-UiText 'Save report' 'احفظ التقرير'
        $ui.Extra.Visibility='Visible'
    } elseif ($id -eq 'changes' -and $state.PendingSnapshot) {
        $ui.Extra.Content=Get-UiText 'Save new snapshot' 'احفظ لقطة جديدة'
        $ui.Extra.Visibility='Visible'
    }
    $ui.PanelLabel.Text = Get-UiText 'Results' 'النتائج'
    $ui.Output.FontFamily = 'Segoe UI'
    $ui.Output.Text = $Text
    $ui.Output.ScrollToHome()
    $ui.ShowTips.Content = Get-UiText 'Show steps' 'عرض الخطوات'
    $ui.ShowTips.Visibility = 'Visible'
    $ui.CopyResult.Visibility = 'Visible'
}

function Show-Instructions {
    Reset-Panel
    $item = $state.Current
    $lang = $state.Lang
    $ui.Status.Text = ''
    $ui.ShowTips.Content = Get-UiText 'Last result' 'آخر نتيجة'
    $ui.ShowTips.Visibility = if ($state.Results.ContainsKey($item.id)) { 'Visible' } else { 'Collapsed' }
    $ui.PanelLabel.Text = Get-UiText 'Before you start' 'قبل البدء'
    $ui.Output.FontFamily = 'Segoe UI'
    $nextLabel = Get-UiText 'What happens next' 'وش الخطوة الجاية؟'
    $steps = @($item.tip.$lang, '', $nextLabel, $item.after.$lang)
    if ($item.id -eq 'drivers') { $steps += @('', $item.review.$lang, '', $item.install.$lang) }
    $ui.Output.Text = $steps -join [Environment]::NewLine
    $ui.Output.Visibility='Collapsed'
    $ui.StepCards.Children.Clear()
    Add-StepCard 1 (Get-UiText 'Get ready' 'استعد') $item.tip.$lang
    Add-StepCard 2 $nextLabel $item.after.$lang
    if ($item.id -eq 'drivers') {
        Add-StepCard 3 (Get-UiText 'Review the selection' 'راجع الاختيار') $item.review.$lang
        Add-StepCard 4 (Get-UiText 'Back up before installing' 'انسخ قبل التثبيت') $item.install.$lang
    } else {
        Add-StepCard 3 (Get-UiText 'Need help?' 'تحتاج مساعدة؟') $item.helpText.$lang
    }
    $ui.StepScroll.Visibility='Visible'
    $ui.StepScroll.ScrollToHome()
    $ui.Output.ScrollToHome()
    $ui.CopyResult.Visibility = 'Collapsed'
}

function Select-Tool([string]$Id) {
    if ($state.Running) { return }
    $item = $catalog.tools | Where-Object { $_.id -eq $Id } | Select-Object -First 1
    if (!$item) { throw 'Unknown tool.' }
    $state.Current = $item
    $ui.SpotIcon.Data=[Windows.Media.Geometry]::Parse($shapes[$Id])
    Fit-Shell
    $lang = $state.Lang
    foreach ($key in $state.Buttons.Keys) {
        $control = $state.Buttons[$key]
        if ($key -eq $Id) {
            $control.Background = $sectionStyle.Ink
            $control.Foreground = '#0C1724'
            $control.FontWeight = 'Bold'
        } else {
            $control.Background = 'Transparent'
            $control.Foreground = '#C1CEDB'
            $control.FontWeight = 'SemiBold'
        }
    }
    $ui.PanelLabel.Foreground = $sectionStyle.Ink
    $ui.More.Foreground = $sectionStyle.Ink
    $ui.Heading.Text = $item.title.$lang
    $ui.Scope.Foreground = $sectionStyle.Ink
    $ui.Scope.FontWeight = if ($item.level -eq 'care') { 'Bold' } else { 'SemiBold' }
    $ui.CommandBox.Visibility = 'Collapsed'
    Set-CommandLabel
    $ui.Scope.Text = $catalog.groups[$item.group].$lang + '    /    ' + $item.scope.$lang
    $ui.Description.Text = $item.desc.$lang
    $ui.Run.Content = $item.action.$lang
    $ui.Command.Text = '.\START-HERE.cmd ' + $item.id + (Get-UiText '' ' ar')
    $ui.Status.Text = ''
    if ($state.Results.ContainsKey($Id)) {
        Set-Result $state.Results[$Id]
        if ($state.LastLang[$Id] -ne $lang) {
            $ui.Status.Text = Get-UiText 'Last result in Arabic' 'آخر نتيجة بالإنجليزية'
        } else {
            $ui.Status.Text = Get-UiText 'Last result this session' 'آخر نتيجة في هذه الجلسة'
        }
    } else {
        Show-Instructions
    }
}

function Show-Language {
    $lang = $state.Lang
    $window.FlowDirection = Get-UiText 'LeftToRight' 'RightToLeft'
    $ui.Brand.Text = Get-UiText "Salman’s Unpaid IT Department" 'قسم سلمان للدعم الفني بدون راتب'
    $window.Title = $ui.Brand.Text + ' · v1.2.0-beta.3'
    $ui.Tagline.Text = Get-UiText 'Ticket closed. Coffee pending.' 'أغلقنا الطلب. القهوة للحين بذمّتك.'
    $script:Language=$lang
    $ui.Invoice.Content=Get-UiText 'Invoice · 0 QAR' 'الفاتورة · ٠ ريال'
    $ui.Invoice.ToolTip=Get-UiText 'Rate the service or save a free invoice picture.' 'قيّم الخدمة أو احفظ صورة الفاتورة المجانية.'
    $ui.Guide.Content=Get-UiText 'Picture guide' 'الشرح بالصور'
    $ui.Lang.Content = Get-UiText 'العربية' 'English'
    $ui.Lang.FlowDirection = Get-UiText 'RightToLeft' 'LeftToRight'
    $ui.CopyResult.Content = Get-UiText 'Copy results' 'نسخ النتائج'
    $ui.CopyCommand.Content = Get-UiText 'Copy command' 'نسخ الأمر'
    $ui.FindHint.Text=Get-UiText 'Find a tool or game' 'ابحث عن أداة أو لعبة'
    $ui.NotFound.Text=Get-UiText 'No matches. Clear the search or try FPS or audio.' 'ما لقينا نتيجة. جرّب كود أو صوت.'
    [Windows.Automation.AutomationProperties]::SetName($ui.Find,$ui.FindHint.Text)
    $ui.QuickGame.Content=Get-UiText 'Game test    /    MW4 + Rivals' 'اختبار اللعب    /    كود ومارفل'
    $ui.QuickDriver.Content=Get-UiText 'Driver manager' 'إدارة التعريفات'
    $ui.ToolNav.Children.Clear()
    $state.Buttons = @{}
    $last = -1
    foreach ($item in $catalog.tools) {
        if ($item.group -ne $last) {
            $last = $item.group
            $h = [Windows.Controls.TextBlock]::new()
            $h.Text = $catalog.groups[$last].$lang
            $h.TextWrapping = 'Wrap'
            $h.FontSize = if ($lang -eq 'ar') { 14 } else { 13 }
            $h.FontWeight = 'Bold'
            $h.Foreground = $sectionStyle.Ink
            $band = [Windows.Controls.Border]::new()
            $band.Background = $sectionStyle.Tint
            $band.BorderBrush = $sectionStyle.Ink
            $band.BorderThickness = '4,0,0,0'
            $band.CornerRadius = '5'
            $band.Margin = '0,12,0,4'
            $band.Padding = '10,5,6,5'
            $band.Tag=[int]$last
            $band.Child = $h
            [void]$ui.ToolNav.Children.Add($band)
        }
        $b = [Windows.Controls.Button]::new()
        $b.Tag = $item.id
        $b.HorizontalContentAlignment = 'Left'
        $b.Padding = '12,8'; $b.Margin='0,1'
        $nav=[Windows.Controls.DockPanel]::new()
        $symbol=[Windows.Shapes.Path]::new()
        $symbol.Width=$symbol.Height=17
        $symbol.Stretch='Uniform';$symbol.Margin='0,0,12,0';$symbol.StrokeThickness=1.55
        $symbol.StrokeStartLineCap='Round';$symbol.StrokeEndLineCap='Round';$symbol.StrokeLineJoin='Round'
        $symbol.Data=[Windows.Media.Geometry]::Parse($shapes[$item.id])
        $paint=[Windows.Data.Binding]::new('Foreground'); $paint.Source=$b
        [void]$symbol.SetBinding([Windows.Shapes.Shape]::StrokeProperty,$paint)
        $name=[Windows.Controls.TextBlock]::new();$name.Text=$item.nav.$lang;$name.TextWrapping='Wrap'
        [void]$nav.Children.Add($symbol);[void]$nav.Children.Add($name)
        $b.Content=$nav
        [Windows.Automation.AutomationProperties]::SetName($b,$item.nav.$lang)
        $b.FontSize = if ($lang -eq 'ar') { 15 } else { 14 }
        $b.ToolTip = $item.desc.$lang
        $b.Add_Click({ param($sender,$eventArgs) Select-Tool $sender.Tag })
        $state.Buttons[$item.id] = $b
        [void]$ui.ToolNav.Children.Add($b)
    }
    Update-Filter
    Select-Tool $state.Current.id
}

function Set-Busy([bool]$Value) {
    $state.Running = $Value
    $ui.ToolNav.IsEnabled = !$Value
    $ui.Find.IsEnabled=!$Value
    $ui.Shortcuts.IsEnabled=!$Value
    $ui.Invoice.IsEnabled = !$Value
    $ui.Run.IsEnabled = !$Value
    $ui.Lang.IsEnabled = !$Value
    $ui.Busy.IsIndeterminate = $Value
}

function Close-Worker {
    $timer.Stop()
    if ($state.Pipe) { $state.Pipe.Dispose(); $state.Pipe = $null }
    if ($state.Space) { $state.Space.Dispose(); $state.Space = $null }
    $state.Job = $null
    Set-Busy $false
}

function Save-Result([string]$Text,[bool]$Failed,[bool]$Cancelled=$false,$Model=$null) {
    $id=$state.Current.id
    $state.Cards.Remove($id)
    if ($id -eq 'share') { $state.CanShare=!$Failed -and !$Cancelled }
    if ($id -eq 'changes') { $state.PendingSnapshot=$null }
    if (!$Failed -and !$Cancelled) {
        if ($Model.Kind -eq 'Dashboard') {
            $state.Cards[$id]=$Model.Cards
            $Text=(Format-CheckCards $Model.Cards) -join [Environment]::NewLine
        } elseif ($Model.Kind -eq 'Inventory') { $state.PendingSnapshot=$Model.Snapshot }
        $state.Ticket=Add-TicketEntry $state.Ticket $id
    }
    if ($Failed) {
        $lang = $state.Lang
        $details = Get-UiText 'Details' 'التفاصيل'
        $Text = @($state.Current.helpText.$lang, '', $details, $Text) -join [Environment]::NewLine
    }
    $state.Results[$state.Current.id] = $Text
    $state.LastLang[$state.Current.id] = $state.Lang
    Set-Result $Text
    if ($Failed) { $ui.Status.Text = Get-UiText 'Could not finish' 'تعذّر الإكمال' }
    elseif ($Cancelled) { $ui.Status.Text=Get-UiText 'Cancelled' 'تم الإلغاء' }
    elseif ($id -eq 'share') { $ui.Status.Text=Get-UiText 'Review before copying. Nothing sent.' 'راجع قبل النسخ. ما أرسلنا شي.' }
    else { $ui.Status.Text = Get-UiText 'Review results below' 'راجع النتائج أدناه' }
}

function Start-Worker {
    if ($state.Running) { return }
    Set-Busy $true
    Reset-Panel
    $ui.ShowTips.Visibility = 'Collapsed'
    $ui.Status.Text = Get-UiText 'Working…' 'جارٍ التنفيذ…'
    $ui.PanelLabel.Text = Get-UiText 'In progress' 'قيد التنفيذ'
    $ui.Output.FontFamily = 'Segoe UI'
    $lang = $state.Lang
    $waitText = Get-UiText 'Keep this window open. Check for a separate Windows question or folder picker.' 'خلّ البرنامج مفتوح وانتبه لو ظهرت نافذة من ويندوز للموافقة أو لاختيار مجلد.'
    if ($state.Current.id -eq 'drivers') {
        $waitText = Get-UiText 'Use the Driver manager window. Close it to return here.' 'كمّل في نافذة إدارة التعريفات. أغلقها عشان ترجع هنا.'
    }
    if ($state.Current.id -eq 'gaming') {
        $waitText=Get-UiText 'Use the Game test window. Close it when you have finished comparing.' 'استخدم نافذة اختبار اللعب وسكّرها بعد المقارنة.'
    }
    if ($state.Current.id -eq 'live') {
        $waitText = Get-UiText 'Use the monitor window. Close it to return here.' 'استخدم نافذة المراقبة. أغلقها عشان ترجع هنا.'
    }
    $ui.Output.Text = @($state.Current.after.$lang, '', $waitText) -join [Environment]::NewLine
    $ui.CopyResult.Visibility = 'Collapsed'
    try {
        # Run on a separate STA thread so Windows dialogs work and the UI stays responsive.
        $state.Space = [System.Management.Automation.Runspaces.RunspaceFactory]::CreateRunspace()
        $state.Space.ApartmentState = 'STA'
        $state.Space.ThreadOptions = 'ReuseThread'
        $state.Space.Open()
        $state.Pipe = [System.Management.Automation.PowerShell]::Create()
        $state.Pipe.Runspace = $state.Space
        [void]$state.Pipe.AddCommand($engine).AddParameter('Task',$state.Current.id).AddParameter('Language',$state.Lang).AddParameter('AsUI',$true)
        $state.Watch = [Diagnostics.Stopwatch]::StartNew()
        $state.Job = $state.Pipe.BeginInvoke()
        $timer.Start()
    } catch {
        Save-Result ($_.Exception.GetBaseException().Message) $true
        Close-Worker
    }
}

$timer.Add_Tick({
    if (!$state.Job) { return }
    if (!$state.Job.IsCompleted) {
        $ui.Status.Text = (Get-UiText 'Working' 'جارٍ التنفيذ') + '   ' + $state.Watch.Elapsed.ToString('mm\:ss')
        return
    }
    try {
        $outputItems=@($state.Pipe.EndInvoke($state.Job))
        $model=$outputItems | Where-Object { $_.Kind -in @('Dashboard','Inventory') } | Select-Object -First 1
        $lines=@($outputItems | Where-Object { $_.Kind -notin @('Dashboard','Inventory') } | ForEach-Object { [string]$_ })
        $cancelled=@($state.Pipe.Streams.Information | Where-Object { $_.Tags -contains 'SalmanCancelled' }).Count -gt 0
        if ($state.Pipe.Streams.Error.Count -gt 0) {
            $lines += @($state.Pipe.Streams.Error | ForEach-Object { $_.Exception.Message })
        }
        Save-Result ($lines -join [Environment]::NewLine) ($state.Pipe.Streams.Error.Count -gt 0) $cancelled $model
    } catch {
        Save-Result ($_.Exception.GetBaseException().Message) $true
    } finally { Close-Worker }
})

function Copy-ToClipboard([string]$Text) {
    try {
        [Windows.Clipboard]::SetText($Text)
        $ui.Status.Text = Get-UiText 'Copied' 'تم النسخ'
    } catch { $ui.Status.Text = Get-UiText 'Clipboard busy. Try again.' 'الحافظة مشغولة. حاول مجدداً.' }
}
$ui.ShowTips.Add_Click({
    if ($state.Running) { return }
    if ($ui.CopyResult.Visibility -eq 'Visible') {
        Show-Instructions
    } else {
        Select-Tool $state.Current.id
    }
})
$ui.More.Add_Click({
    if ($ui.CommandBox.Visibility -eq 'Visible') {
        $ui.CommandBox.Visibility = 'Collapsed'
    } else {
        $ui.CommandBox.Visibility = 'Visible'
    }
    Set-CommandLabel
})
$ui.CopyResult.Add_Click({ Copy-ToClipboard $ui.Output.Text })
$ui.CopyCommand.Add_Click({ Copy-ToClipboard $ui.Command.Text })
$ui.Run.Add_Click({ Start-Worker })
$ui.Find.Add_TextChanged({ Update-Filter })
$ui.Find.Add_KeyDown({
    param($sender,$e)
    if ($e.Key -eq 'Escape') {$ui.Find.Clear();$e.Handled=$true}
    if ($e.Key -eq 'Return') {
        foreach ($entry in $catalog.tools) {
            if ($state.Buttons[$entry.id].Visibility -eq 'Visible') { Select-Tool $entry.id;break }
        }
        $e.Handled=$true
    }
})
$ui.QuickGame.Add_Click({ $ui.Find.Clear(); Select-Tool 'gaming'; $state.Buttons['gaming'].BringIntoView() })
$ui.QuickDriver.Add_Click({ $ui.Find.Clear(); Select-Tool 'drivers'; $state.Buttons['drivers'].BringIntoView() })
$window.Add_SizeChanged({ Fit-Shell })
$ui.Invoice.Add_Click({
    try { Show-Invoice $state.Ticket }
    catch { $ui.Status.Text=(Get-UiText 'Invoice unavailable. ' 'تعذّر عرض الفاتورة. ')+$_.Exception.Message }
})
$ui.Guide.Add_Click({
    try {
        $guide=Join-Path (Split-Path $PSScriptRoot -Parent) 'docs\Salmans-IT-Guide-v1.2.html'
        Start-Process -FilePath $guide -ErrorAction Stop
    } catch { $ui.Status.Text=Get-UiText 'Open the HTML guide in the docs folder.' 'افتح دليل HTML من مجلد docs.' }
})
$ui.Extra.Add_Click({
    if ($state.Running) { return }
    try {
        if ($state.Current.id -eq 'share' -and $state.CanShare) {
            $folder=Pick-Folder (Get-UiText 'Where should the report go?' 'وين نحفظ التقرير؟') $true
            if (!$folder) { return }
            $saved=Join-Path $folder ((New-BackupName 'Support')+'.txt')
            Write-NewText $saved $state.Results['share']
        } elseif ($state.Current.id -eq 'changes' -and $state.PendingSnapshot) {
            if (!(Confirm-Task (Get-UiText 'Use this scan as your new baseline? Earlier snapshots stay on this PC.' 'تبي تعتمد هالفحص للمقارنة الجاية؟ اللقطات السابقة بتبقى على جهازك.'))) { return }
            $saved=Save-Inventory $state.PendingSnapshot (Get-HistoryFolder)
            $state.PendingSnapshot=$null
            $ui.Extra.Visibility='Collapsed'
            $state.Results['changes']+=( [Environment]::NewLine + (Get-UiText 'New baseline saved.' 'حفظنا اللقطة الجديدة.') )
            Set-Result $state.Results['changes']
        } else { return }
        $ui.Status.Text=Get-UiText 'Saved to your chosen folder.' 'تم الحفظ في المجلد المختار.'
        $ui.Status.ToolTip=$saved
    } catch { $ui.Status.Text=Get-UiText 'Could not save. Check your local folder and free space.' 'تعذّر الحفظ. تأكد من المجلد والمساحة.' }
})
$ui.Lang.Add_Click({
    if (!$state.Running) {
        $state.Lang = Get-UiText 'ar' 'en'
        Show-Language
    }
})
$window.Add_Closing({
    param($sender,$ev)
    if ($state.Running) {
        $ev.Cancel = $true
        $ui.Status.Text = Get-UiText 'Finish the open task first.' 'أكمل المهمة المفتوحة أولاً.'
    }
})

Show-Language
if ($TestUI) {
    $window.WindowStartupLocation='Manual';$window.ShowInTaskbar=$false;$window.Left=-10000;$window.Top=-10000;$window.ShowActivated=$false
    $window.Show();$window.UpdateLayout()
    foreach ($locale in @('en','ar')) {
        $state.Lang = $locale
        Show-Language
        Select-Tool 'check'
        $window.Width=1140;$window.Height=808;$window.UpdateLayout()
        & (Join-Path (Split-Path $PSScriptRoot -Parent) 'tests/Views.ps1') $window 'Home' $locale
        $window.Width=760;$window.Height=525;$window.UpdateLayout()
        foreach ($entry in $catalog.tools) {
            Select-Tool $entry.id
            $window.UpdateLayout()
            if ($ui.Run.ActualHeight -lt 26 -or $ui.StepScroll.ActualHeight -lt 32) {throw ('Small layout failed '+$entry.id)}
        }
        foreach ($query in 'COD','MW4','Rivals','كود','مارفل') {
            $ui.Find.Text=$query
            if ($state.Buttons.gaming.Visibility -ne 'Visible' -or $state.Buttons.saves.Visibility -ne 'Collapsed') {throw 'Game search failed'}
        }
        $ui.Find.Text='بلوتوث'
        if ($state.Buttons.drivers.Visibility -ne 'Visible') {throw 'Driver search'}
        $ui.Find.Clear()
        $headers = @($ui.ToolNav.Children | Where-Object { $_ -is [Windows.Controls.Border] })
        if ($headers.Count -ne $catalog.groups.Count) { throw 'Missing section header.' }
        foreach ($header in $headers) {
            if (!$header.Child.Foreground.ToString().EndsWith('63E5C2') -or !$header.BorderBrush.ToString().EndsWith('63E5C2') -or !$header.Background.ToString().EndsWith('15333A')) { throw 'All sections must share the same mint highlight.' }
        }
        foreach ($item in $catalog.tools) {
            Select-Tool $item.id
            if ($ui.StepCards.Children.Count -lt 3 -or $ui.StepScroll.Visibility -ne 'Visible' -or !$ui.SpotIcon.Data) {throw 'Missing tool instructions'}
            $accent = $sectionStyle.Ink.Substring(1)
            if (!$state.Buttons[$item.id].Background.ToString().EndsWith($accent) -or !$ui.PanelLabel.Foreground.ToString().EndsWith($accent)) { throw ('Missing section highlight for ' + $item.id) }
            if ($ui.Heading.Text -ne $item.title.$locale -or $ui.Run.Content -ne $item.action.$locale) { throw ('Invalid layout ' + $item.id) }
            if ($ui.CommandBox.Visibility -ne 'Collapsed') { throw 'Commands should be optional.' }
            if ($ui.Output.Text -notlike ('*' + $item.after.$locale + '*')) { throw 'Missing next step.' }
            if ($window.Title -ne ($ui.Brand.Text + ' · v1.2.0-beta.3') -or $ui.Brand.Text -eq '') { throw 'Check the brand.' }
            $want = '.\START-HERE.cmd ' + $item.id + (Get-UiText '' ' ar')
            if ($ui.Command.Text -ne $want) { throw 'The command must match the language and tool.' }
        }
    }
    & (Join-Path (Split-Path $PSScriptRoot -Parent) 'tests\Desktop.ps1')
    Save-Result 'Example' $false
    $state.Lang = 'en'
    Show-Language
    if ($ui.Output.Text -ne 'Example') { throw 'Result lost on language change.' }
    Show-Instructions
    if (!$ui.Output.Text.Contains($state.Current.tip.en)) { throw 'Instructions lost after result.' }
    Select-Tool $state.Current.id
    if ($ui.Output.Text -ne 'Example') { throw 'Result lost after showing instructions.' }
    $window.Close()
    'UI smoke check passed.'
    return
}
[void]$window.ShowDialog()
