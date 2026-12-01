@{
    Id              = 'disable-tailored-experiences'
    Name            = 'Turn off tailored experiences'
    Category        = 'Privacy'
    Summary         = 'Stop Windows from using diagnostic data to personalize tips and ads.'
    Why             = 'Less profiling from diagnostic data.'
    Risk            = 'Low'
    RestartExplorer = $false
    Registry        = @(
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy'; Name = 'TailoredExperiencesWithDiagnosticDataEnabled'; Type = 'DWord'; Value = 0 }
    )
}
