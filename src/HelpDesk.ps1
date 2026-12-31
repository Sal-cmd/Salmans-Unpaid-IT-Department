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
foreach ($element in @('Lang','Invoice','Guide','CardScroll','CardList','Extra','Brand','Tagline','ToolNav','Scope','Heading','Description','Run','Status','PanelLabel','Busy','Output','CopyResult','ShowTips','More','CommandBox','Command','CopyCommand')) {
    $ui[$element] = $window.FindName($element)
    if ($null -eq $ui[$element]) { throw ('Missing control ' + $element) }
}
$state = @{
    Ticket=(New-Ticket); Cards=@{}; CanShare=$false; PendingSnapshot=$null
    Lang=$Language; Current=$catalog.tools[0]; Running=$false; Buttons=@{}
    Job=$null; Pipe=$null; Space=$null; Watch=$null; Results=@{}; LastLang=@{}
}
$sectionStyle = @{ Ink='#63E5C2'; Tint='#15333A' }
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
    $ui.Output.ScrollToHome()
    $ui.CopyResult.Visibility = 'Collapsed'
}

function Select-Tool([string]$Id) {
    if ($state.Running) { return }
    $item = $catalog.tools | Where-Object { $_.id -eq $Id } | Select-Object -First 1
    if (!$item) { throw 'Unknown tool.' }
    $state.Current = $item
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
    $window.Title = 'Mint · v1.2.0-beta.1 · ' + $ui.Brand.Text
    $ui.Tagline.Text = Get-UiText 'Ticket closed. Coffee pending.' 'أغلقنا الطلب. القهوة للحين بذمّتك.'
    $script:Language=$lang
    $ui.Invoice.Content=Get-UiText 'Invoice · 0 QAR' 'الفاتورة · ٠ ريال'
    $ui.Invoice.ToolTip=Get-UiText 'Rate the service or save a free invoice picture.' 'قيّم الخدمة أو احفظ صورة الفاتورة المجانية.'
    $ui.Guide.Content=Get-UiText 'Picture guide' 'الشرح بالصور'
    $ui.Lang.Content = Get-UiText 'العربية' 'English'
    $ui.Lang.FlowDirection = Get-UiText 'RightToLeft' 'LeftToRight'
    $ui.CopyResult.Content = Get-UiText 'Copy results' 'نسخ النتائج'
    $ui.CopyCommand.Content = Get-UiText 'Copy command' 'نسخ الأمر'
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
            $band.Child = $h
            [void]$ui.ToolNav.Children.Add($band)
        }
        $b = [Windows.Controls.Button]::new()
        $b.Tag = $item.id
        $b.HorizontalContentAlignment = 'Left'
        $b.Padding = '12,8'; $b.Margin='0,1'
        $b.Content = $item.nav.$lang
        $b.FontSize = if ($lang -eq 'ar') { 15 } else { 14 }
        $b.ToolTip = $item.desc.$lang
        $b.Add_Click({ param($sender,$eventArgs) Select-Tool $sender.Tag })
        $state.Buttons[$item.id] = $b
        [void]$ui.ToolNav.Children.Add($b)
    }
    Select-Tool $state.Current.id
}

function Set-Busy([bool]$Value) {
    $state.Running = $Value
    $ui.ToolNav.IsEnabled = !$Value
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
$ui.Invoice.Add_Click({
    try { Show-Invoice $state.Ticket }
    catch { $ui.Status.Text=(Get-UiText 'Invoice unavailable. ' 'تعذّر عرض الفاتورة. ')+$_.Exception.Message }
})
$ui.Guide.Add_Click({
    try {
        $guide=Join-Path (Split-Path $PSScriptRoot -Parent) 'docs\Salmans-IT-Guide-Mint-v1.2.html'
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
    foreach ($locale in @('en','ar')) {
        $state.Lang = $locale
        Show-Language
        $headers = @($ui.ToolNav.Children | Where-Object { $_ -is [Windows.Controls.Border] })
        if ($headers.Count -ne $catalog.groups.Count) { throw 'Missing section header.' }
        foreach ($header in $headers) {
            if (!$header.Child.Foreground.ToString().EndsWith('63E5C2') -or !$header.BorderBrush.ToString().EndsWith('63E5C2') -or !$header.Background.ToString().EndsWith('15333A')) { throw 'All sections must share the same mint highlight.' }
        }
        foreach ($item in $catalog.tools) {
            Select-Tool $item.id
            $accent = $sectionStyle.Ink.Substring(1)
            if (!$state.Buttons[$item.id].Background.ToString().EndsWith($accent) -or !$ui.PanelLabel.Foreground.ToString().EndsWith($accent)) { throw ('Missing section highlight for ' + $item.id) }
            if ($ui.Heading.Text -ne $item.title.$locale -or $ui.Run.Content -ne $item.action.$locale) { throw ('Invalid layout ' + $item.id) }
            if ($ui.CommandBox.Visibility -ne 'Collapsed') { throw 'Commands should be optional.' }
            if ($ui.Output.Text -notlike ('*' + $item.after.$locale + '*')) { throw 'Missing next step.' }
            if ($window.Title -ne ('Mint · v1.2.0-beta.1 · ' + $ui.Brand.Text) -or $ui.Brand.Text -eq '') { throw 'Check the brand.' }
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
