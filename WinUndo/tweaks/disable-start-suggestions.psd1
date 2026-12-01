@{
    Id              = 'disable-start-suggestions'
    Name            = 'Turn off Start menu suggestions'
    Category        = 'Start'
    Summary         = 'Remove suggested apps and promoted content from Start.'
    Why             = 'Start shows your apps, not ads.'
    Risk            = 'Low'
    RestartExplorer = $false
    Registry        = @(
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SystemPaneSuggestionsEnabled'; Type = 'DWord'; Value = 0 }
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SubscribedContent-338388Enabled'; Type = 'DWord'; Value = 0 }
    )
}
