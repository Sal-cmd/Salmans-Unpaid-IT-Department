# Device inventory remains independent of installation. Web results are never installation inputs.
function Get-DeviceGroup([string]$Class,[string]$Title) {
    if ($Class -in 'MEDIA','AudioEndpoint' -or $Title -match '\baudio\b|microphone|\bspeakers?\b|headphones?') { return 'Audio' }
    if ($Class -eq 'Bluetooth' -or $Title -match '\bBluetooth\b') { return 'Bluetooth' }
    if ($Class -eq 'Display' -or $Title -match '\bgraphics\b|\bGeForce\b|\bRadeon\b') { return 'Graphics' }
    if ($Title -match 'Wi-?Fi|Wireless (LAN|Network)|\bWLAN\b|\b802\.11') { return 'WiFi' }
    if ($Class -eq 'Net' -or $Title -match 'Ethernet|\bGbE\b') { return 'Ethernet' }
    if ($Class -eq 'System' -and $Title -match 'chipset|SMBus|SM Bus|GPIO|PCI Express Root|PCI Bridge|AMD PSP|Intel.*Management Engine') { return 'Chipset' }
    'Other'
}
function Get-GroupName($Key) {
    switch ($Key) {
        Audio {Get-DText 'Audio' 'الصوت'}
        Bluetooth {Get-DText 'Bluetooth' 'البلوتوث'}
        WiFi {Get-DText 'Wi-Fi' 'الواي فاي'}
        Ethernet {Get-DText 'Ethernet' 'الشبكة السلكية'}
        Graphics {Get-DText 'Graphics' 'كرت الشاشة'}
        Chipset {Get-DText 'Chipset' 'طقم الرقاقات'}
        default {Get-DText 'Other devices' 'أجهزة أخرى'}
    }
}
function Test-SecondaryDevice($P) {
    if ($P.ConfigManagerErrorCode) { return $false }
    return ($P.PNPClass -in 'AudioEndpoint','SoftwareDevice','SoftwareComponent','BluetoothVirtual','PrintQueue' -or
        $P.DeviceID -match '^(SWD|ROOT|BTHENUM|BTHLEDEVICE|BTH)\\' -or
        $P.Name -match 'Virtual|WAN Miniport|Debug Network Adapter|Bluetooth Device \(|Enumerator|Loopback|Hyper-V|Direct Virtual|TAP-Windows|VMware|VPN Adapter|Teredo')
}
function Get-FocusedDevices($Rows,[string]$Query,[string]$Category,[bool]$ShowAll) {
    $q=$Query.Trim()
    foreach ($row in $Rows) {
        if (!$ShowAll -and ($row.Secondary -or $row.Group -eq 'Other') -and !$row.Problem) { continue }
        if ($Category -and $row.Group -ne $Category) { continue }
        $words=($row.Title,$row.Detail,$row.Note,$row.Tags -join ' ')
        if (!$q -or $words.IndexOf($q,[StringComparison]::OrdinalIgnoreCase) -ge 0) { $row }
    }
}
function Get-SourceModel([string]$Maker,[string]$Board,[string]$Product,[string]$Windows) {
    $url=''; $exact=''; $code=''
    $model=if ($Product -and $Product -notmatch 'System Product Name|Default string|To be filled') { $Product } else { $Board }
    if ($Maker -match 'ASUS|ASUSTeK') {
        $url='https://www.asus.com/support/download-center/'
        if ($Product -match '(?<![A-Z0-9])G614JV(?![A-Z0-9])' -or $Board -eq 'G614JV') {
            $code='G614JV'; $exact='G614JV'
        } elseif ($Board.Trim() -match '^ROG STRIX X870-([AF]) GAMING WIFI$') {
            $code='X870-'+$Matches[1].ToUpperInvariant()
            $exact='ROG STRIX '+$code+' GAMING WIFI'
            $model=$exact
        }
        if ($exact) { $url='https://www.asus.com/supportonly/'+[uri]::EscapeDataString($exact.ToLowerInvariant())+'/helpdesk_download/' }
    } elseif ($Maker -match 'Gigabyte') { $url='https://www.gigabyte.com/Support' }
    elseif ($Maker -match 'Micro-Star|\bMSI\b') { $url='https://www.msi.com/support' }
    elseif ($Maker -match 'Dell') { $url='https://www.dell.com/support/home' }
    elseif ($Maker -match 'Hewlett|^HP\b') { $url='https://support.hp.com/drivers' }
    elseif ($Maker -match 'Lenovo') { $url='https://pcsupport.lenovo.com/' }
    if (!$model) { $model=Get-DText 'Model unknown' 'الموديل غير معروف' }
    [pscustomobject]@{Maker=$Maker; Board=$Board; Model=$model; Windows=$Windows; Code=$code; Exact=$exact; Url=$url}
}
function Get-DriverMachine {
    try {
        $b=Get-CimInstance Win32_BaseBoard -ErrorAction Stop | Select-Object -First 1
        $pc=Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
        $os=Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
        Get-SourceModel ($pc.Manufacturer+' '+$b.Manufacturer) $b.Product $pc.Model ($os.Caption+' / '+$os.BuildNumber)
    } catch { Get-SourceModel '' '' '' '' }
}
function Get-VersionState([string]$Current,[string]$Candidate) {
    if ($Candidate -notmatch '^\d+(\.\d+){1,3}$' -or $Current -notmatch '^\d+(\.\d+){1,3}$') {return 'Unknown'}
    $a=$Current -as [version]; $b=$Candidate -as [version]
    if (!$a -or !$b -or $a.Major -ne $b.Major -or $Current.Split('.').Count -ne $Candidate.Split('.').Count) {return 'Unknown'}
    if ($a -eq $b) {return 'Equal'}
    if ($b -lt $a) {return 'Older'}
    'Higher'
}
function Format-VersionState($State,[bool]$Manual=$false) {
    if ($Manual) {
        switch ($State) {
            Equal {return (Get-DText 'Same version. No version change.' 'نفس الإصدار. ما فيه فرق.')}
            Higher {return (Get-DText 'Higher number. Confirm the device and date before installing.' 'الرقم أعلى. تأكّد من القطعة والتاريخ قبل التثبيت.')}
            Older {return (Get-DText 'Lower number. Keep your installed driver.' 'الرقم أقل. احتفظ بتعريفك.')}
        }
    }
    switch ($State) {
        Equal { Get-DText 'Up to date with this listing' 'محدّث حسب هالقائمة' }
        Higher { Get-DText 'Higher ASUS version · check device compatibility' 'رقم أعلى عند أسوس · تأكّد من التوافق أول' }
        Older { Get-DText 'Older listing · keep installed' 'المعروض أقدم · خلّ تعريفك الحالي' }
        default { Get-DText 'Unable to verify · check the model and version series' 'تعذّر التحقق · راجع الموديل وتسلسل الإصدارات' }
    }
}
function ConvertFrom-BoardPage([string]$Html,[string]$Model) {
    if (!$Model -or !$Html -or $Html.Length -gt 12582912) {throw 'Invalid product page'}
    $plain=($Html -replace '(?is)<(script|style)\b[^>]*>.*?</\1>',' ' -replace '<[^>]+>',' ')
    $plain=([Net.WebUtility]::HtmlDecode($plain) -replace '\s+',' ')
    if ($plain.IndexOf($Model,[StringComparison]::OrdinalIgnoreCase) -lt 0) {throw 'Different product page'}
    $keys=[ordered]@{
        I226='Intel I226 LAN driver'
        MTWifi='(?:MTK|MediaTek) Wi-?Fi Driver'
        MTBT='(?:MTK|MediaTek) Bluetooth Driver'
        RTUSB='Realtek USB Audio Driver'
        RTPort='Realtek Audio'
        IntelBT='Intel Bluetooth'
        IntelWifi='Intel (?:Wireless LAN|WLAN|Wireless Lan Driver|Wi-Fi)'
    }
    $items=@{}
    foreach ($k in $keys.Keys) {
        $expr='\b'+$keys[$k]+'\s+(?:Version\s*)?[vV]?(\d+(?:\.\d+){2,3})\b([^<>]{0,142}?)(20\d{2}[/.-]\d{2}[/.-]\d{2})'
        foreach ($m in [regex]::Matches($plain,$expr,'IgnoreCase')) {
            if ($m.Groups[2].Value -match '(?i)Windows\s*10' -and $m.Groups[2].Value -notmatch '11') { continue }
            $date=$m.Groups[3].Value -replace '[/\.]','-'
            if (!$items.ContainsKey($k) -or $items[$k].Date -lt $date) {
                $items[$k]=[pscustomobject]@{Version=$m.Groups[1].Value;Date=$date}
            }
        }
    }
    if (!$items.Count) {throw 'No verified product entries'}
    return $items
}
function Get-BoardPage($DeviceModel) {
    # Only exact strings from our local model list can generate an outbound request.
    $profile=Get-SourceModel 'ASUS' $DeviceModel.Exact $DeviceModel.Exact ''
    if (!$DeviceModel.Code -or !$profile.Exact -or $profile.Url -ne $DeviceModel.Url) { throw 'Unknown model' }
    Add-Type -AssemblyName System.Net.Http
    $client=[Net.Http.HttpClient]::new()
    try {
        $client.Timeout=[TimeSpan]::FromSeconds(12)
        $client.MaxResponseContentBufferSize=12582912
        $response=$client.GetAsync($profile.Url).GetAwaiter().GetResult()
        try {
            if (!$response.IsSuccessStatusCode -or $response.RequestMessage.RequestUri.Scheme -ne 'https' -or $response.RequestMessage.RequestUri.Host -ne 'www.asus.com') { throw 'Site unavailable' }
            $html=$response.Content.ReadAsStringAsync().GetAwaiter().GetResult()
            return (ConvertFrom-BoardPage $html $profile.Exact)
        } finally { $response.Dispose() }
    } finally { $client.Dispose() }
}
function Get-ListingId($Row,$Machine) {
    $ids=$Row.Hardware -join ' '
    if ($Machine.Code -in 'X870-A','X870-F') {
        if ($Row.Group -eq 'Ethernet' -and $Row.Title -match 'I226[- ]V\b' -and $ids -match 'VEN_8086&DEV_125C') {return 'I226'}
        if ($Row.Group -eq 'WiFi' -and $Row.Title -match 'MT7925' -and $ids -match 'VEN_14C3&DEV_7925') {return 'MTWifi'}
        if ($Row.Group -eq 'Bluetooth' -and $Row.Title -match 'MediaTek.*Bluetooth Adapter' -and $ids -match 'USB\\VID_' -and $Row.Provider -match 'MediaTek') {return 'MTBT'}
        if ($Row.Group -eq 'Audio' -and $Row.Title -match 'Realtek.*USB.*Audio' -and $ids -match 'VID_0BDA') {return 'RTUSB'}
    }
    if ($Machine.Code -eq 'G614JV') {
        if ($Row.Group -eq 'Audio' -and $Row.Title -match 'Realtek.*Audio' -and $ids -match 'VEN_10EC') {return 'RTPort'}
        if ($Row.Group -eq 'Bluetooth' -and $Row.Provider -match 'Intel' -and $ids -match 'VID_8087') {return 'IntelBT'}
        if ($Row.Group -eq 'WiFi' -and $Row.Provider -match 'Intel' -and $ids -match 'VEN_8086') {return 'IntelWifi'}
    }
    return ''
}
function Get-SourceRows($Devices,$Machine,$Listing,[bool]$Live) {
    foreach ($row in $Devices) {
        if ($row.Secondary -or $row.Group -notin 'Audio','WiFi','Bluetooth','Ethernet','Graphics','Chipset') {continue}
        $key=Get-ListingId $row $Machine
        $candidate=if ($key -and $Listing) {$Listing[$key]}
        $ver=if ($row.Version) {$row.Version} else {'—'}
        $theirs=if ($candidate) {$candidate.Version+'   ('+$candidate.Date+')'} else {'—'}
        $state='Unknown'
        if ($Live -and $candidate -and !$row.Problem -and $Machine.Windows -match 'Windows 11') {
            $state=Get-VersionState $row.Version $candidate.Version
            if ($state -eq 'Higher' -and $row.Date -and ([datetime]$row.Date).ToString('yyyy-MM-dd') -gt $candidate.Date) { $state='Unknown' }
        }
        $mine=if ($row.Date) {$ver+'   ('+([datetime]$row.Date).ToString('yyyy-MM-dd')+')'} else {$ver}
        $detail=(Get-DText 'Installed   {0}' 'المثبّت   {0}') -f $mine
        if ($Machine.Code) { $detail+=(Get-DText '      /      ASUS   {0}' '      /      أسوس   {0}') -f $theirs }
        $note=Format-VersionState $state
        if ($row.Title -match 'AMD High Definition Audio') {
            $note=Get-DText 'AMD display audio · check AMD graphics support separately. Realtek is a different device.' 'صوت الشاشة من AMD · راجع تعريفات الرسوميات من AMD. ريلتك قطعة ثانية.'
        } elseif (!$Live -and !$candidate) { $note=Get-DText 'No live comparison yet' 'ما تمت المقارنة المباشرة' }
        [pscustomobject]@{Title=$row.Title; Detail=$detail; Note=$note; Verdict=$state}
    }
}

