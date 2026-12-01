@{
    Id              = 'classic-context-menu'
    Name            = 'Classic right-click menu (Windows 11)'
    Category        = 'Explorer'
    Summary         = 'Bring back the full right-click menu without Show more options.'
    Why             = 'One click fewer for every Copy path, Open with, or 7-Zip action.'
    Risk            = 'Low'
    RestartExplorer = $true
    Registry        = @(
        @{ Path = 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32'; Name = ''; Type = 'String'; Value = '' }
    )
}
