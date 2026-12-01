@{
    RootModule        = 'WinUndo.psm1'
    ModuleVersion     = '0.1.0'
    GUID              = 'b0e8c6a4-5f0e-4f4e-9a55-3c1d7f6a2e11'
    Author            = 'Gerard Recinto'
    Copyright         = '(c) Gerard Recinto. MIT License.'
    Description       = 'Windows tweaks you can read, preview, and undo. Every tweak is a small data file, nothing changes without your say-so, and every change is journaled.'
    PowerShellVersion = '5.1'
    FunctionsToExport = @(
        'Get-WinUndoTweak'
        'Test-WinUndoTweak'
        'Invoke-WinUndoTweak'
        'Undo-WinUndoTweak'
        'Get-WinUndoJournal'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
    PrivateData       = @{
        PSData = @{
            Tags       = @('Windows', 'Registry', 'Tweaks', 'Privacy', 'Undo', 'Windows11', 'Windows10')
            LicenseUri = 'https://github.com/gerardrecinto/winundo/blob/main/LICENSE'
            ProjectUri = 'https://github.com/gerardrecinto/winundo'
        }
    }
}
