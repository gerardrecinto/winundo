@{
    Id              = 'disable-advertising-id'
    Name            = 'Turn off the advertising ID'
    Category        = 'Privacy'
    Summary         = 'Stop apps from using your advertising ID for cross-app profiling.'
    Why             = 'Less tracking, nothing breaks.'
    Risk            = 'Low'
    RestartExplorer = $false
    Registry        = @(
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo'; Name = 'Enabled'; Type = 'DWord'; Value = 0 }
    )
}
