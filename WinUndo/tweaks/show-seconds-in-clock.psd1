@{
    Id              = 'show-seconds-in-clock'
    Name            = 'Show seconds in the taskbar clock'
    Category        = 'Explorer'
    Summary         = 'Add seconds to the system tray clock (Windows 11 22H2 and later).'
    Why             = 'Handy when you time things or check clock drift.'
    Risk            = 'Low'
    RestartExplorer = $true
    Registry        = @(
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'ShowSecondsInSystemClock'; Type = 'DWord'; Value = 1 }
    )
}
