# Local performance picture. The only variable text comes from fixed labels or numeric metrics.
function Add-GameReportRow($Parent,[string[]]$Cells,[string]$Color,[int]$Size) {
    $line=[Windows.Controls.Primitives.UniformGrid]::new()
    $line.Rows=1; $line.Columns=$Cells.Length
    foreach ($word in $Cells) {
        $cell=[Windows.Controls.TextBlock]::new()
        $cell.Text=$word; $cell.Foreground=$Color; $cell.FontSize=$Size
        $cell.FontWeight='SemiBold';$cell.Margin='0,7';$cell.TextAlignment='Center';$cell.VerticalAlignment='Center'
        if ($Size -gt 17) { $cell.FlowDirection='LeftToRight' }
        [void]$line.Children.Add($cell)
    }
    [void]$Parent.Children.Add($line)
}
function Add-GameReportPlot($Plot,$Stats,[double]$MaxTime,[string]$Color) {
    $step=$Plot.Width/$Stats.Peaks.Length
    for ($j=0;$j -lt $Stats.Peaks.Length;$j++) {
        $ms=$Stats.Peaks[$j]
        if ($ms -le 0) {continue}
        $bar=[Windows.Shapes.Rectangle]::new()
        $bar.Height=[math]::Max(1.0,[double](70.0*$ms/$MaxTime))
        $bar.Width=[math]::Max(1.0,[double]($step*.84))
        $bar.Fill=if ($ms -gt 25) {'#FF8F95'} else {$Color}
        [Windows.Controls.Canvas]::SetBottom($bar,0)
        [Windows.Controls.Canvas]::SetLeft($bar,[double]($j*$step))
        [void]$Plot.Children.Add($bar)
    }
    $point=[Windows.Shapes.Line]::new()
    $point.X1=$point.X2=$step*($Stats.PeakSecond+0.5); $point.Y2=73
    $point.Stroke='#EDFAFF'; $point.StrokeThickness=2; $point.StrokeDashArray='2 2'
    [void]$Plot.Children.Add($point)
}
function New-GamePicture($A,$B,[string]$Family='Other',[int]$Target=120) {
    if (!$A -or !$B -or (Get-PairIssue $A $B)) {throw 'Two matching results required'}
    if ($A.Setup.Target) { $Target=[int]$A.Setup.Target }
    if ($A.Setup.Family) { $Family=[string]$A.Setup.Family }
    if ($Target -lt 1 -or $Target -gt 1000) {throw 'Invalid target'}
    [xml]$markup=Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot 'GameReport.xaml')
    $reader=[Xml.XmlNodeReader]::new($markup)
    try { $card=[Windows.Markup.XamlReader]::Load($reader) } finally {$reader.Dispose()}
    $labels=@{}
    foreach ($node in $markup.SelectNodes('//*[@Name]')) {
        $id=$node.GetAttribute('Name')
        $labels[$id]=$card.FindName($id)
        if (!$labels[$id]) {throw ('Missing card field '+$id)}
    }
    $labels.Sheet.FlowDirection=Get-Text 'LeftToRight' 'RightToLeft'
    $labels.ReportTitle.Text=Get-Text "Salman’s Unpaid IT Department    /    Game test   ·   v1.2" 'قسم سلمان للدعم الفني بدون راتب    /    اختبار اللعب   ·   ١٫٢'
    $labels.Source.Text=switch ($A.Source) {
        Demo {Get-Text 'EXAMPLE ONLY' 'مثال فقط'}
        Capture {'PresentMon'}
        File {Get-Text 'CSV IMPORT' 'ملفات مستوردة'}
        default {throw 'Unexpected source'}
    }
    if ($A.Source -eq 'Demo') {$labels.Source.Foreground='#FFDB91';$labels.Stamp.Background='#4F3923'}
    $labels.Game.Text=Get-MatchLabel $Family
    $labels.Target.Text=(Get-Text 'Target {0} FPS   ·   {1:N2} ms per frame   ·   Slow threshold above {2:N2} ms' 'الهدف {0} إطار في الثانية   ·   {1:N2} ملّي ثانية للإطار   ·   حدّ البطء فوق {2:N2} ملّي ثانية') -f $Target,(1000.0/$Target),(2000.0/$Target)
    $labels.Decision.Text=Get-PairVerdict $A $B
    $labels.Metrics.Text=Get-Text 'Before and after' 'قبل التغيير وبعده'
    $headings=if ($Language -eq 'ar') { @('التجربة','متوسط الإطارات','أبطأ ١٪','P99 بالملّي ثانية','تجاوز الضعف','فوق ٢٥ ملّي ثانية') }
        else { @('Run','Average FPS','1% low FPS','P99 (ms)','Over 2×','Over 25 ms') }
    Add-GameReportRow $labels.Table $headings '#B8CEDC' 17
    $worst=[math]::Max(25.0,[math]::Max([double]$A.Stats.Worst,[double]$B.Stats.Worst))
    foreach ($key in 'A','B') {
        $s=if ($key -eq 'A') { $A.Stats } else { $B.Stats }
        $tint=if ($key -eq 'A') {'#FFD489'} else {'#78EACC'}
        $row=@($key,('{0:N1}' -f $s.Average),('{0:N1}' -f $s.Low),('{0:N2}' -f $s.P99Ms),[string]$s.OverTwice($Target),[string]$s.Spikes)
        Add-GameReportRow $labels.Table $row $tint 24
        $labels['Legend'+$key].Text=(Get-Text '{0}   ·   {1:N1} s   ·   {2:N0} frames   ·   Slowest {3:N2} ms near {4} s' '{0}   ·   {1:N1} ثانية   ·   {2:N0} إطار   ·   أبطأ إطار {3:N2} ملّي ثانية قرب الثانية {4}') -f $key,$s.Seconds,$s.Count,$s.Worst,$s.PeakSecond
        Add-GameReportPlot $labels['Plot'+$key] $s $worst $tint
    }
    $labels.Key.Text=Get-Text 'Higher 1% lows are better. Lower P99 is better. The last two columns count individual frames.' 'الأعلى أفضل في أبطأ ١٪، والأقل أفضل في P99. آخر عمودين يحسبون عدد الإطارات.'
    $labels.Timeline.Text=Get-Text 'Slowest frame each second' 'أبطأ إطار في كل ثانية'
    $labels.ChartKey.Text=(Get-Text 'Red marks seconds with a frame over 25 ms. The dotted line marks the worst second. Both charts use 0–{0:N1} ms.' 'الأحمر لثانية فيها إطار تجاوز ٢٥ ملّي ثانية. الخط المنقّط يحدد أسوأ ثانية. مقياس الرسمين من صفر إلى {0:N1} ملّي ثانية.') -f $worst
    $labels.Footer.Text=if ($A.Source -eq 'Demo') {
        Get-Text 'Illustrative data only. Run the test in your game for your own results.' 'هذه أرقام للتوضيح فقط. اختبر لعبتك عشان تشوف نتايجك.'
    } elseif ($A.Setup.Generated) {
        Get-Text 'Frame generation or external scaling was marked on. In-game FPS can differ.' 'توليد الإطارات أو التحجيم الخارجي مفعّل حسب اختيارك. ممكن يختلف عدّاد اللعبة.'
    } else {Get-Text 'Application frame timings. Repeat the route under the same conditions before keeping a change.' 'توقيت إطارات التطبيق. كرّر المسار بنفس الظروف قبل اعتماد التغيير.'}
    $card.Measure([Windows.Size]::new(1080,[double]::PositiveInfinity))
    $card.Arrange([Windows.Rect]::new(0,0,1080,$card.DesiredSize.Height))
    $card.UpdateLayout()
    $card
}
function Save-GamePicture($Card,[string]$File) {
    if ([IO.Path]::GetExtension($File) -ne '.png') {throw 'PNG only'}
    $null=Resolve-LocalFolder ([IO.Path]::GetDirectoryName($File))
    if ($Card.ActualHeight -lt 500 -or $Card.ActualHeight -gt 3000) {throw 'Invalid card bounds'}
    $bmp=[Windows.Media.Imaging.RenderTargetBitmap]::new(1080,[int][math]::Ceiling($Card.ActualHeight),96,96,[Windows.Media.PixelFormats]::Pbgra32)
    $bmp.Render($Card)
    $encoder=[Windows.Media.Imaging.PngBitmapEncoder]::new()
    $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
    $stream=[IO.File]::Open($File,'CreateNew','Write','None')
    try { $encoder.Save($stream) } finally { $stream.Dispose() }
}
