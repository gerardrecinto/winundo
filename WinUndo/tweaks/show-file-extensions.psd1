@{
    Id              = 'show-file-extensions'
    Name            = 'Show file extensions'
    Category        = 'Explorer'
    Summary         = 'Show .exe, .pdf and other extensions in File Explorer.'
    Why             = 'Hidden extensions make invoice.pdf.exe look like a PDF.'
    Risk            = 'Low'
    RestartExplorer = $true
    Registry        = @(
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'HideFileExt'; Type = 'DWord'; Value = 0 }
    )
}
