@{
    Id              = 'disable-web-search-in-start'
    Name            = 'Turn off web results in Start search'
    Category        = 'Start'
    Summary         = 'Search only your PC from the Start menu.'
    Why             = 'Faster results, and what you type stays local.'
    Risk            = 'Low'
    RestartExplorer = $true
    Registry        = @(
        @{ Path = 'HKCU:\Software\Policies\Microsoft\Windows\Explorer'; Name = 'DisableSearchBoxSuggestions'; Type = 'DWord'; Value = 1 }
    )
}
