<div align="center">

# WinUndo

**Windows tweaks you can read, preview, and undo.**

[![CI](https://github.com/gerardrecinto/winundo/actions/workflows/ci.yml/badge.svg)](https://github.com/gerardrecinto/winundo/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![PowerShell 5.1 and 7](https://img.shields.io/badge/PowerShell-5.1%20%7C%207-5391FE)

[Website](https://gerardrecinto.github.io/winundo/) · [Try it](#try-it) · [Add a tweak](CONTRIBUTING.md)

</div>

Most Windows tweak scripts ask you to trust a few thousand lines of code. WinUndo is built the other way around:

- Every tweak is a small data file in [`WinUndo/tweaks`](WinUndo/tweaks). No code, just the registry values it sets. Read one in ten seconds.
- Nothing changes until you ask. `-WhatIf` shows exactly what would happen.
- Every change is journaled first. `Undo-WinUndoTweak` puts back the exact old value, type, and any key it created.
- CI runs apply then undo against a real Windows registry on every pull request, and checks the registry ends up identical.

It only touches the current user's settings by default. No services, no scheduled tasks, no downloads, no telemetry of its own.

## Try it

Windows PowerShell 5.1 or PowerShell 7. No admin needed for the shipped tweaks.

```powershell
git clone https://github.com/gerardrecinto/winundo
cd winundo
Import-Module ./WinUndo/WinUndo.psd1

Test-WinUndoTweak | Format-Table          # audit, read-only
Invoke-WinUndoTweak -Id show-file-extensions -WhatIf    # preview
Invoke-WinUndoTweak -Id show-file-extensions            # apply
Undo-WinUndoTweak                                       # put it back
```

Apply a whole group with `Invoke-WinUndoTweak -Category Privacy`. List what exists with `Get-WinUndoTweak`.

## What ships in 0.1

| Category | Tweaks |
|---|---|
| Explorer | show file extensions, show hidden files, open to This PC, seconds in the clock, classic right-click menu (Windows 11) |
| Privacy | advertising ID off, tailored experiences off, tips and suggested content off |
| Start | Start menu suggestions off, web results in Start search off |
| Accessibility | Sticky Keys shortcut off |

Each one says why it exists in its `Why` field. Whether a setting does anything depends on your Windows build. CI proves the registry change and the undo, not what a given build does with the value.

## How undo works

Before the first write, WinUndo saves a journal under `%LOCALAPPDATA%\WinUndo\journal` with the old value and type of every entry it will touch, and which parent keys did not exist. `Undo-WinUndoTweak` replays that journal backwards. `Get-WinUndoJournal` lists them. Used journals get a `.undone` suffix.

Known limits: it restores `DWord`, `String`, and `QWord` values. If a target value already exists as another type, undo will not round-trip it. Explorer-level tweaks need an Explorer restart or sign out (`-RestartExplorer` does the restart).

## Add a tweak

A tweak is one file. Copy [`WinUndo/tweaks/show-file-extensions.psd1`](WinUndo/tweaks/show-file-extensions.psd1), change the values, and open a pull request. See [CONTRIBUTING.md](CONTRIBUTING.md). Good first issues are labeled.

## Why not one of the big tweak tools

Those are great and much bigger. WinUndo is narrower on purpose: small enough to audit, and undo is part of every change instead of an afterthought.

## License

MIT
