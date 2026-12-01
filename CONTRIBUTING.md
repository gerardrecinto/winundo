# Contributing

Adding a tweak is the best way to help, and it is one file.

## Add a tweak

1. Copy `WinUndo/tweaks/show-file-extensions.psd1` to `WinUndo/tweaks/<your-id>.psd1`. The file name is the `Id`: lowercase words joined by dashes.
2. Fill in `Name`, `Category`, `Summary`, `Why`, `Risk`, and the `Registry` entries.
3. Use `HKCU:` where you can. `HKLM:` tweaks require an elevated shell and need a clear reason in `Why`.
4. Only `DWord`, `String`, and `QWord` values. Plain ASCII, no code.
5. Run the tests: `Invoke-Pester ./tests` (Pester 5).
6. In the pull request, say which Windows build you checked it on and what you saw change.

A tweak will not be merged if you cannot say what it does and how to tell it worked. "Everyone uses it" is not a reason.

## Fix the engine

Engine code is `WinUndo/WinUndo.psm1`. Everything that touches the registry goes through the `Read-RegValue`, `Write-RegValue`, `Remove-RegValue`, and `Remove-RegKey` functions so `tests/Engine.Tests.ps1` can fake it. Keep it that way. Add a test with the fix.

## Pull requests

Keep them small. One tweak or one fix per pull request. CI must pass on Windows PowerShell 5.1 and PowerShell 7.
