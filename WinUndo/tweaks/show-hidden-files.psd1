@{
    Id              = 'show-hidden-files'
    Name            = 'Show hidden files'
    Category        = 'Explorer'
    Summary         = 'Show files and folders marked hidden.'
    Why             = 'You can see what is actually on disk.'
    Risk            = 'Low'
    RestartExplorer = $true
    Registry        = @(
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'Hidden'; Type = 'DWord'; Value = 1 }
    )
}
