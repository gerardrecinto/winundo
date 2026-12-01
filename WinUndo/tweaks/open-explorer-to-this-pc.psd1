@{
    Id              = 'open-explorer-to-this-pc'
    Name            = 'Open Explorer to This PC'
    Category        = 'Explorer'
    Summary         = 'Start File Explorer on This PC instead of Home or Quick access.'
    Why             = 'Drives first, no recent-files list on launch.'
    Risk            = 'Low'
    RestartExplorer = $true
    Registry        = @(
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'LaunchTo'; Type = 'DWord'; Value = 1 }
    )
}
