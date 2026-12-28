# Called by HelpDesk -TestUI on an STA. Use only fabricated results.
foreach ($locale in 'en','ar') {
    $state.Lang=$locale
    Show-Language
    $state.Ticket=New-Ticket
    Select-Tool 'health'
    Save-Result 'cancelled' $false $true
    Save-Result 'error' $true
    if ($state.Ticket.Services.Count) { throw 'A failed or cancelled task appeared on the invoice.' }
    $rows=@(Get-CheckCards @{MemoryGB=16;AvailableGB=2;FreeGB=80;TotalGB=250;Drives=@('Healthy');Restart=$false})
    Save-Result '' $false $false ([pscustomobject]@{Kind='Dashboard';Cards=$rows})
    if ($ui.CardScroll.Visibility -ne 'Visible' -or $ui.CardList.Items.Count -ne 4 -or !$ui.Output.Text.Contains($rows[0].Label)) { throw 'Dashboard failed.' }
    Show-Instructions
    if ($ui.CardScroll.Visibility -ne 'Collapsed') { throw 'Dashboard should hide when showing steps.' }
    Select-Tool 'health'
    if ($ui.CardScroll.Visibility -ne 'Visible') { throw 'Dashboard lost.' }
    Select-Tool 'share'
    Save-Result 'Demo preview' $false
    if ($ui.Extra.Visibility -ne 'Visible' -or !$state.CanShare) { throw 'Report save missing.' }
    Select-Tool 'changes'
    Save-Result 'Demo comparison' $false $false ([pscustomobject]@{Kind='Inventory';Snapshot=@{Schema=1}})
    if ($ui.Extra.Visibility -ne 'Visible' -or !$state.PendingSnapshot) { throw 'Snapshot button missing.' }
    Select-Tool 'check'
    if ($ui.Extra.Visibility -ne 'Collapsed' -or $state.Ticket.Services.Count -ne 3) { throw 'Shared UI state leaked.' }
    Show-Invoice $state.Ticket -CheckLayout
    Show-LiveWindow -TestUI
}
'Invoice, PNG export, all 5 rating buttons, coffee, dashboards and monitor layouts passed.'
