# A ticket lives in memory. Only approved catalog IDs appear on a receipt.
function New-Ticket {
    @{ Number=[guid]::NewGuid().ToString('N').Substring(0,6).ToUpperInvariant()
       Date=(Get-Date -Format 'yyyy-MM-dd'); Services=@(); Stars=0; Coffee=$false }
}

function Add-TicketEntry($Ticket,[string]$Id) {
    if ($Ticket.Coffee) { $Ticket=New-Ticket }
    if ($Id -notin $Ticket.Services) { $Ticket.Services += $Id }
    return $Ticket
}

function Get-ReviewReply([int]$Score) {
    switch ($Score) {
        1 { Get-UiText 'Your complaint has been forwarded to management. Unfortunately, Salman is also management.' 'حوّلنا شكواك للإدارة. للأسف، سلمان هو الإدارة بعد.' }
        2 { Get-UiText 'Salman has been placed on unpaid leave. Nothing has changed.' 'عطينا سلمان إجازة بدون راتب. ما تغيّر شي.' }
        3 { Get-UiText 'Average performance. Outstanding value for money.' 'أداء عادي. بس مقابل اللي دفعته؟ صفقة العمر.' }
        4 { Get-UiText 'Salman will spend the next 3–5 business days wondering what happened to the fifth star.' 'سلمان بيقعد من ٣ إلى ٥ أيام عمل يفكّر وين راحت النجمة الخامسة.' }
        5 { Get-UiText 'Congratulations! Salman received a 100% raise. Previous salary 0 QAR. New salary 0 QAR.' 'مبروك! زاد راتب سلمان ١٠٠٪. الراتب السابق ٠ ريال. الراتب الجديد ٠ ريال.' }
        default { Get-UiText 'Choose any star. You can change your mind.' 'اضغط أي نجمة. تقدر تغيّر رأيك.' }
    }
}

function Save-ReceiptPicture($Receipt,[string]$File) {
    $Receipt.UpdateLayout()
    $w=$Receipt.ActualWidth
    $h=$Receipt.ActualHeight
    if ($w -le 0 -or $h -le 0) { throw 'Receipt has no size.' }
    # Render the entire receipt, even if a long list scrolls off screen.
    $visual=[Windows.Media.DrawingVisual]::new()
    $painter=$visual.RenderOpen()
    try {
        $brush=[Windows.Media.VisualBrush]::new($Receipt)
        $painter.DrawRectangle($brush,$null,[Windows.Rect]::new(0,0,$w,$h))
    } finally { $painter.Close() }
    $bitmap=[Windows.Media.Imaging.RenderTargetBitmap]::new([int][math]::Ceiling($w*2),[int][math]::Ceiling($h*2),192,192,[Windows.Media.PixelFormats]::Pbgra32)
    $bitmap.Render($visual)
    $encoder=[Windows.Media.Imaging.PngBitmapEncoder]::new()
    $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
    $stream=[IO.File]::Open($File,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
    try { $encoder.Save($stream) } finally { $stream.Dispose() }
}

function Show-Invoice($Ticket,[switch]$CheckLayout) {
    [xml]$receiptXml=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Invoice.xaml') -Encoding UTF8 -Raw
    $reader=[Xml.XmlNodeReader]::new($receiptXml)
    try { $bill=[Windows.Markup.XamlReader]::Load($reader) } finally { $reader.Dispose() }
    if ($window.IsVisible) { $bill.Owner=$window }
    $bill.Height=[math]::Min($bill.Height,[Windows.SystemParameters]::WorkArea.Height)
    $bill.Width=[math]::Min($bill.Width,[Windows.SystemParameters]::WorkArea.Width)
    $bill.FlowDirection=Get-UiText 'LeftToRight' 'RightToLeft'
    $c=@{}
    foreach ($k in 'Receipt','Ref','OwnerName','TitleText','Technician','Rows','Total','Due','Pay','Prompt','Stars','Rating','Joke','Closed','CoffeeTitle','CoffeeReply','Disclaimer','Save','Coffee','Done','Notice','Scroller') {
        $c[$k]=$bill.FindName($k)
    }
    $lang=$state.Lang
    $bill.Title=$c.TitleText.Text=Get-UiText 'Official service invoice' 'فاتورة الخدمات الرسمية'
    $c.OwnerName.Text=$ui.Brand.Text
    $c.Ref.Text='#'+$Ticket.Number
    $c.Technician.Text=(Get-UiText 'Technician  Salman   ·   Still unpaid' 'الفني  سلمان   ·   للحين بدون راتب')+'   /   '+$Ticket.Date
    $c.Due.Text=Get-UiText 'Total due' 'المبلغ المستحق'
    $c.Pay.Text=Get-UiText 'Payment accepted in coffee. Preferably an iced V60.' 'نقبل الدفع بالقهوة، ويفضّل V60 بارد.'
    $c.Prompt.Text=Get-UiText 'Please leave a five-star review with my imaginary HR department.' 'قيّمني بخمس نجوم عند قسم الموارد البشرية الخيالي.'
    $c.CoffeeTitle.Text=Get-UiText 'Ticket closed. Coffee pending.' 'أغلقنا الطلب. القهوة للحين بذمّتك.'
    $c.CoffeeReply.Text=Get-UiText 'Finance notified. Salman is also the finance department.' 'بلّغنا قسم المالية. سلمان هو قسم المالية بعد.'
    $c.Disclaimer.Text=Get-UiText 'Just for fun. No money, messages or ratings are sent.' 'للمزح بس. ما نسحب فلوس ولا نرسل رسائل أو تقييمات.'
    $c.Save.Content=Get-UiText 'Save invoice' 'احفظ الفاتورة'
    $c.Save.ToolTip=Get-UiText 'Choose a folder to save a new PNG picture.' 'اختر مجلد عشان تحفظ صورة جديدة.'
    $c.Done.Content=Get-UiText 'Close' 'إغلاق'
    function Add-ReceiptLine([string]$Label,[string]$Price='0.00 QAR') {
        $line=[Windows.Controls.DockPanel]::new()
        $line.Margin='0,2'
        $priceTag=[Windows.Controls.TextBlock]::new()
        $priceTag.FlowDirection='LeftToRight'
        $priceTag.Text=$Price
        $priceTag.FontWeight='SemiBold'
        [Windows.Controls.DockPanel]::SetDock($priceTag,'Right')
        [void]$line.Children.Add($priceTag)
        $text=[Windows.Controls.TextBlock]::new()
        $text.Text=$Label
        $text.TextWrapping='Wrap'
        $text.Foreground='#D4E2EF'
        [void]$line.Children.Add($text)
        [void]$c.Rows.Children.Add($line)
    }
    if (!$Ticket.Services.Count) { Add-ReceiptLine (Get-UiText 'Sample · Try My PC specs first' 'مثال · جرّب مواصفات جهازي أول شي') }
    foreach ($id in $Ticket.Services) {
        $item=$catalog.tools | Where-Object { $_.id -eq $id } | Select-Object -First 1
        if ($item) { Add-ReceiptLine $item.nav.$lang }
    }
    Add-ReceiptLine (Get-UiText 'Emotional damage' 'الأضرار النفسية')
    Add-ReceiptLine (Get-UiText 'Friends & family discount' 'خصم الأهل والأصدقاء') '−0.00 QAR'
    function Paint-Ticket {
        $score=$Ticket.Stars
        foreach ($star in $c.Stars.Children) {
            $star.Foreground=if ([int]$star.Tag -le $score) { '#FFCB67' } else { '#99ADC1' }
            $star.Content=if ([int]$star.Tag -le $score) { '★' } else { '☆' }
        }
        $c.Rating.Text=if ($score) { "$score / 5" } else { Get-UiText 'How did we do?' 'وش رايك بخدمتنا؟' }
        $c.Joke.Text=Get-ReviewReply $score
        $c.Closed.Visibility=if ($Ticket.Coffee) { 'Visible' } else { 'Collapsed' }
        $c.Coffee.Content=if ($Ticket.Coffee) { Get-UiText '☕  Coffee pending' '☕  بانتظار القهوة' } else { Get-UiText '☕  I owe you a coffee' '☕  قهوتك عليّ' }
        $c.Coffee.IsEnabled=!$Ticket.Coffee
    }
    foreach ($i in 1..5) {
        $star=[Windows.Controls.Button]::new()
        $star.Tag=$i
        $star.MinWidth=48
        $star.FontFamily='Segoe UI Symbol'
        $star.Padding='8,3'
        $star.FontSize=28
        $star.ToolTip=(Get-UiText 'Rate {0} out of 5' 'تقييم {0} من 5') -f $i
        [Windows.Automation.AutomationProperties]::SetName($star,$star.ToolTip)
        $star.Add_Click({
            param($sender,$e)
            $Ticket.Stars=[int]$sender.Tag
            Paint-Ticket
            $c.Notice.Text=''
            $c.Joke.BringIntoView()
        })
        [void]$c.Stars.Children.Add($star)
    }
    $c.Coffee.Add_Click({
        $Ticket.Coffee=$true
        Paint-Ticket
        $c.Notice.Text=''
        $c.Scroller.ScrollToEnd()
    })
    $c.Save.Add_Click({
        try {
            $dest=Pick-Folder (Get-UiText 'Save invoice picture here' 'احفظ صورة الفاتورة هنا') $true
            if (!$dest) { return }
            $file=Join-Path $dest ((New-BackupName ('Invoice-'+$Ticket.Number))+'.png')
            Save-ReceiptPicture $c.Receipt $file
            $c.Notice.Text=(Get-UiText 'Saved  ' 'تم الحفظ  ')+$file
            $c.Notice.ToolTip=$file
        } catch { $c.Notice.Text=Get-UiText 'Could not save. Try another local folder.' 'تعذّر الحفظ. جرّب مجلد ثاني على جهازك.' }
    })
    Paint-Ticket
    if ($CheckLayout) {
        # Window starts Collapsed. Create its presentation source before measuring the scroll content.
        $bill.ShowInTaskbar=$false
        $bill.ShowActivated=$false
        $bill.WindowStartupLocation='Manual'
        $bill.Left=-10000
        $bill.Top=-10000
        $bill.Height=500
        $bill.Show()
        $bill.UpdateLayout()
        $seen=@()
        foreach ($star in $c.Stars.Children) {
            $star.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
            if ($Ticket.Stars -ne $star.Tag -or !$c.Joke.Text -or $seen -contains $c.Joke.Text) { throw 'Star click failed.' }
            $seen+=$c.Joke.Text
        }
        $c.Coffee.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
        if ($seen.Count -ne 5 -or !$Ticket.Coffee -or $c.Coffee.IsEnabled -or $c.Closed.Visibility -ne 'Visible' -or $c.Total.Text -ne '0.00 QAR') { throw 'Invoice check failed.' }
        $tmp=Join-Path ([IO.Path]::GetTempPath()) ((New-BackupName 'MockInvoice')+'.png')
        try {
            $bill.UpdateLayout()
            Save-ReceiptPicture $c.Receipt $tmp
            if ((Get-Item -LiteralPath $tmp).Length -lt 1500) { throw 'Invoice picture missing.' }
            $bytes=[IO.File]::ReadAllBytes($tmp)
            $inStream=[IO.MemoryStream]::new($bytes)
            try {
                $frame=[Windows.Media.Imaging.BitmapFrame]::Create($inStream,'PreservePixelFormat','OnLoad')
                if ($frame.PixelHeight -le (2*$c.Scroller.ViewportHeight) -or $frame.PixelWidth -lt 500) { throw 'Receipt lost its offscreen rows.' }
            } finally { $inStream.Dispose() }
        } finally { if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) } }
        $bill.Close()
        return
    }
    [void]$bill.ShowDialog()
}
