@{
    Id              = 'disable-sticky-keys-shortcut'
    Name            = 'Turn off the Sticky Keys shortcut'
    Category        = 'Accessibility'
    Summary         = 'Stop the Sticky Keys prompt when you tap Shift five times.'
    Why             = 'Games and fast typing stop popping the dialog.'
    Risk            = 'Low'
    RestartExplorer = $false
    Registry        = @(
        @{ Path = 'HKCU:\Control Panel\Accessibility\StickyKeys'; Name = 'Flags'; Type = 'String'; Value = '506' }
    )
}
