$panel.Source=$null; $panel.Scope=''
$labels=@('','Audio','Bluetooth','WiFi','Ethernet','Graphics','Chipset','Other')
$controls.Source.Content=Get-DText 'Manufacturer' 'الشركة المصنّعة'
$controls.AllItems.Content=Get-DText 'Show all devices' 'عرض كل الأجهزة'
$controls.FindSource.Content=Get-DText 'Check ASUS' 'تحقق من أسوس'
$controls.Visit.Content=Get-DText 'Official support' 'الدعم الرسمي'
$controls.Vendor.Content=Get-DText 'AMD audio help' 'صوت AMD'
$controls.Compare.Content=Get-DText 'Compare' 'قارن'
$controls.VersionLabel.Text=Get-DText 'Offered version' 'إصدار من برنامج ثاني'
$controls.NewVersion.ToolTip=Get-DText 'Example 26.40.3.71. Enter only the offered version.' 'مثال 26.40.3.71. اكتب رقم الإصدار المقترح فقط.'
[void]$controls.Groups.Items.Add((Get-DText 'All categories' 'كل الفئات'))
foreach ($g in $labels[1..7]) { [void]$controls.Groups.Items.Add((Get-GroupName $g)) }
$controls.Groups.SelectedIndex=0
$controls.Groups.Add_SelectionChanged({
    if ($controls.Groups.SelectedIndex -ge 0) {
        $panel.Scope=$labels[$controls.Groups.SelectedIndex]
        if ($panel.Scope -eq 'Other') {$controls.AllItems.IsChecked=$true}
        if ($panel.Tab -eq 'Devices' -and $panel.Data -and !$panel.Job) { Show-DriverTab 'Devices' }
    }
})
$controls.AllItems.Add_Click({ if ($panel.Scope -eq 'Other' -and !$controls.AllItems.IsChecked) {$controls.Groups.SelectedIndex=0}; Show-DriverTab 'Devices' })
$controls.Source.Add_Click({Show-DriverTab 'Source'})
$controls.Visit.Add_Click({
    if (!$TestUI -and $panel.Data.Machine.Url) {
        try { Start-Process -FilePath $panel.Data.Machine.Url -ErrorAction Stop }
        catch { $controls.Status.Text=$panel.Data.Machine.Url }
    }
})
$controls.Vendor.Add_Click({
    if (!$TestUI) {
        try { Start-Process -FilePath 'https://www.amd.com/en/support/download/drivers.html' -ErrorAction Stop }
        catch { $controls.Status.Text='https://www.amd.com/en/support/download/drivers.html' }
    }
})
function Set-MakerList($Data) {
    $panel.Source=$null
    $controls.NewVersion.Clear()
    $controls.Parts.Items.Clear()
    $panel.Candidates=@($Data.Devices | Where-Object { !$_.Secondary -and $_.Group -in 'Audio','Bluetooth','WiFi','Ethernet','Graphics','Chipset' } |
        Sort-Object @{ Expression={ if ($_.Title -match 'AMD High Definition Audio|MediaTek Bluetooth Adapter|MT7925') {0} else {1} } },Title)
    [void]$controls.Parts.Items.Add((Get-DText 'Choose the same device…' 'اختر نفس القطعة…'))
    foreach ($device in $panel.Candidates) { [void]$controls.Parts.Items.Add($device.Title+'    '+$device.Version) }
    $controls.Parts.SelectedIndex=0
    $controls.FindSource.IsEnabled=[bool]$Data.Machine.Code
    $controls.Visit.IsEnabled=[bool]$Data.Machine.Url
}
function Show-SourceRows {
    $machine=$panel.Data.Machine
    $stateText=Get-DText 'Confirm this model, then press Check ASUS. Only its public support page is requested.' 'تأكّد من الموديل واضغط تحقق من أسوس. نطلب صفحة الدعم العامة فقط.'
    if (!$machine.Code) { $stateText=Get-DText 'Automatic lookup unavailable for this model. Check the exact model on the official support site.' 'المقارنة التلقائية غير متاحة لهالموديل. اختَر الموديل الصحيح في موقع الشركة.' }
    elseif ($panel.Source) {
        $stateText=if ($panel.Source.Checked) {Get-DText 'ASUS page checked. A dash means no verified listing. This list never installs anything.' 'فحصنا صفحة أسوس. الشرطة تعني ما لقينا تطابق مؤكّد. هالقائمة ما تثبّت شي.'}
        else {Get-DText 'Unable to verify the ASUS page. Open Official support or retry. No installation offered.' 'تعذّر التحقق من صفحة أسوس. افتح الدعم الرسمي أو أعد المحاولة. ما راح نعرض تثبيت.'}
    }
    $info=[pscustomobject]@{Title=$machine.Model+'  ·  '+$machine.Windows; Detail=$stateText
        Note=(Get-DText 'Comparing with Norton? Pick the device above and type the proposed version from View details.' 'تبي تقارن مع نورتن؟ اختر القطعة فوق واكتب الإصدار المقترح من عرض التفاصيل.')}
    Add-DriverRow $info
    foreach ($entry in (Get-SourceRows $panel.Candidates $machine $panel.Source.Items ([bool]$panel.Source.Checked))) { Add-DriverRow $entry }
    $controls.Status.Text=Get-DText 'Only compare the same model. Different numbering needs a manual check. Windows offers appear under Updates.' 'قارن نفس الموديل فقط. إذا الترقيم مختلف تأكد يدويًا. تحديثات ويندوز في التحديثات.'
}
$controls.Compare.Add_Click({
    $n=$controls.Parts.SelectedIndex-1
    $v=$controls.NewVersion.Text.Trim() -replace '^[vV]',''
    if ($n -lt 0 -or $n -ge $panel.Candidates.Count -or $v -notmatch '^\d+(\.\d+){1,3}$') {
        $controls.Status.Text=Get-DText 'Choose the device and type the version offered by the other app, e.g. 26.40.3.71.' 'اختر الجهاز واكتب رقم الإصدار المقترح من البرنامج الثاني مثل 26.40.3.71.'
        return
    }
    $choice=$panel.Candidates[$n]
    $controls.Status.Text=$choice.Title+'   '+$choice.Version+'   /   '+$v+'   ·   '+(Format-VersionState (Get-VersionState $choice.Version $v) $true)
})
$controls.FindSource.Add_Click({
    if ($TestUI -or $adminReview -or $panel.Job -or !$panel.Data.Machine.Code) {return}
    $msg=(Get-DText 'Is this your model?  {0}  Only its ASUS page will be checked. No serial numbers or hardware IDs are sent. Nothing will install.' 'هذا موديلك؟  {0}  بنفحص صفحة أسوس العامة فقط. ما نرسل أرقام القطع أو الأرقام التسلسلية وما نثبّت شي.') -f $panel.Data.Machine.Model
    if ([Windows.MessageBox]::Show($dialog,$msg,$dialog.Title,'YesNo','Question','No') -eq 'Yes') { Start-DriverWorker 'Source' }
})
