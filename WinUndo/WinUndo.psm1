Set-StrictMode -Version Latest

$script:TweakRoot = Join-Path $PSScriptRoot 'tweaks'

function Get-DefaultJournalPath {
    if ($env:LOCALAPPDATA) {
        Join-Path $env:LOCALAPPDATA 'WinUndo\journal'
    } else {
        Join-Path $HOME '.winundo/journal'
    }
}

# --- Thin registry layer. Everything that touches the registry goes through these six
# --- functions so the engine can be unit tested with an in-memory fake.

function ConvertTo-RegName([string]$Name) {
    if ($Name -eq '') { '(default)' } else { $Name }
}

function Read-RegValue {
    param([string]$Path, [string]$Name)
    $result = [pscustomobject]@{ KeyExists = $false; Exists = $false; Value = $null; Type = $null }
    if (-not (Test-Path -LiteralPath $Path)) { return $result }
    $result.KeyExists = $true
    $key = Get-Item -LiteralPath $Path
    $names = $key.GetValueNames()
    if ($names -notcontains $Name) { return $result }
    $result.Exists = $true
    $result.Value = $key.GetValue($Name, $null, 'DoNotExpandEnvironmentNames')
    $result.Type = [string]$key.GetValueKind($Name)
    $result
}

function Write-RegValue {
    param([string]$Path, [string]$Name, [string]$Type, $Value)
    if (-not (Test-Path -LiteralPath $Path)) {
        $null = New-Item -Path $Path -Force
    }
    $null = New-ItemProperty -LiteralPath $Path -Name (ConvertTo-RegName $Name) -PropertyType $Type -Value $Value -Force
}

function Remove-RegValue {
    param([string]$Path, [string]$Name)
    Remove-ItemProperty -LiteralPath $Path -Name (ConvertTo-RegName $Name) -ErrorAction SilentlyContinue
}

function Remove-RegKey {
    param([string]$Path)
    if (Test-Path -LiteralPath $Path) { Remove-Item -LiteralPath $Path -Recurse -Force }
}

function Get-FirstMissingKey {
    # Returns the topmost key in $Path that does not exist yet, or $null when the whole path exists.
    param([string]$Path)
    $missing = $null
    $current = $Path
    while ($current -and -not (Test-Path -LiteralPath $current)) {
        $missing = $current
        $parent = Split-Path -Path $current -Parent
        if ($parent -eq $current -or $parent -match '^[A-Za-z]+:\\?$') { break }
        $current = $parent
    }
    $missing
}

function Test-IsElevated {
    if ($env:OS -ne 'Windows_NT') { return $false }
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    (New-Object Security.Principal.WindowsPrincipal $id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# --- Tweak loading

function Import-TweakFile {
    param([string]$File)
    $t = Import-PowerShellDataFile -LiteralPath $File
    [pscustomobject]@{
        Id              = $t.Id
        Name            = $t.Name
        Category        = $t.Category
        Summary         = $t.Summary
        Why             = $t.Why
        Risk            = $t.Risk
        RestartExplorer = [bool]$t['RestartExplorer']
        Registry        = @($t['Registry'])
        File            = $File
    }
}

function Get-WinUndoTweak {
    <#
    .SYNOPSIS
    Lists the tweaks WinUndo knows about.
    .EXAMPLE
    Get-WinUndoTweak -Category Privacy
    #>
    [CmdletBinding()]
    param(
        [string]$Id,
        [string]$Category,
        [string]$TweakPath = $script:TweakRoot
    )
    Get-ChildItem -LiteralPath $TweakPath -Filter '*.psd1' -File |
        Sort-Object Name |
        ForEach-Object { Import-TweakFile $_.FullName } |
        Where-Object { (-not $Id -or $_.Id -like $Id) -and (-not $Category -or $_.Category -eq $Category) }
}

# --- Audit

function Get-RegState($Entry) {
    $now = Read-RegValue -Path $Entry.Path -Name $Entry.Name
    $applied = $now.Exists -and ("$($now.Value)" -eq "$($Entry.Value)")
    [pscustomobject]@{ Applied = $applied; Current = $now }
}

function Test-WinUndoTweak {
    <#
    .SYNOPSIS
    Reports whether each tweak is applied. Read-only.
    .EXAMPLE
    Test-WinUndoTweak | Format-Table
    #>
    [CmdletBinding()]
    param(
        [string]$Id,
        [string]$Category,
        [string]$TweakPath = $script:TweakRoot
    )
    foreach ($t in Get-WinUndoTweak -Id $Id -Category $Category -TweakPath $TweakPath) {
        $states = @($t.Registry | ForEach-Object { Get-RegState $_ })
        $applied = @($states | Where-Object Applied).Count
        $state = if ($applied -eq $states.Count) { 'Applied' } elseif ($applied -eq 0) { 'NotApplied' } else { 'Partial' }
        [pscustomobject]@{
            Id       = $t.Id
            Category = $t.Category
            Name     = $t.Name
            Risk     = $t.Risk
            State    = $state
        }
    }
}

# --- Apply

function Invoke-WinUndoTweak {
    <#
    .SYNOPSIS
    Applies tweaks. Use -WhatIf to preview. Every change is written to a journal first.
    .EXAMPLE
    Invoke-WinUndoTweak -Id show-file-extensions -WhatIf
    .EXAMPLE
    Invoke-WinUndoTweak -Id show-file-extensions
    .EXAMPLE
    Invoke-WinUndoTweak -Category Privacy
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    param(
        [string]$Id,
        [string]$Category,
        [switch]$RestartExplorer,
        [string]$TweakPath = $script:TweakRoot,
        [string]$JournalPath = (Get-DefaultJournalPath)
    )
    if (-not $Id -and -not $Category) {
        throw 'Pick what to apply: -Id <tweak> or -Category <name>. List them with Get-WinUndoTweak.'
    }
    $tweaks = @(Get-WinUndoTweak -Id $Id -Category $Category -TweakPath $TweakPath)
    if ($tweaks.Count -eq 0) { throw "No tweak matches Id '$Id' Category '$Category'." }

    $entries = @()
    $needsRestart = $false
    foreach ($t in $tweaks) {
        foreach ($r in $t.Registry) {
            if ($r.Path -like 'HKLM:*' -and -not (Test-IsElevated)) {
                throw "Tweak '$($t.Id)' changes HKLM and needs an elevated PowerShell."
            }
        }
        $target = "$($t.Id): $($t.Name)"
        if (-not $PSCmdlet.ShouldProcess($target, 'Apply')) { continue }
        foreach ($r in $t.Registry) {
            $before = Read-RegValue -Path $r.Path -Name $r.Name
            $entries += [pscustomobject]@{
                TweakId    = $t.Id
                Path       = $r.Path
                Name       = $r.Name
                Existed    = $before.Exists
                OldValue   = $before.Value
                OldType    = $before.Type
                CreatedKey = if ($before.KeyExists) { $null } else { Get-FirstMissingKey $r.Path }
            }
        }
        if ($t.RestartExplorer) { $needsRestart = $true }
    }
    if ($entries.Count -eq 0) { return }

    # Journal first, so a crash halfway still leaves a way back.
    $null = New-Item -ItemType Directory -Path $JournalPath -Force
    $file = Join-Path $JournalPath ('{0}.json' -f (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
    [pscustomobject]@{ Created = (Get-Date).ToString('o'); Entries = $entries } |
        ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $file -Encoding UTF8

    foreach ($t in $tweaks) {
        if ($entries.TweakId -notcontains $t.Id) { continue }
        foreach ($r in $t.Registry) {
            Write-RegValue -Path $r.Path -Name $r.Name -Type $r.Type -Value $r.Value
        }
    }
    Write-Verbose "Journal written to $file"

    if ($needsRestart) {
        if ($RestartExplorer) {
            Stop-Process -Name explorer -Force
        } else {
            Write-Warning 'Restart Explorer or sign out for this to take effect. Re-run with -RestartExplorer to do it for you.'
        }
    }
    [pscustomobject]@{ Journal = $file; Changed = @($entries.TweakId | Select-Object -Unique) }
}

# --- Undo

function Get-WinUndoJournal {
    <#
    .SYNOPSIS
    Lists saved journals, newest first.
    #>
    [CmdletBinding()]
    param([string]$JournalPath = (Get-DefaultJournalPath))
    if (-not (Test-Path -LiteralPath $JournalPath)) { return }
    Get-ChildItem -LiteralPath $JournalPath -Filter '*.json' -File | Sort-Object Name -Descending | ForEach-Object {
        $j = Get-Content -LiteralPath $_.FullName -Raw | ConvertFrom-Json
        [pscustomobject]@{
            File    = $_.FullName
            Created = $j.Created
            Tweaks  = @($j.Entries.TweakId | Select-Object -Unique) -join ', '
        }
    }
}

function Undo-WinUndoTweak {
    <#
    .SYNOPSIS
    Restores the registry to what it was before a journaled apply.
    .EXAMPLE
    Undo-WinUndoTweak            # undoes the latest apply
    .EXAMPLE
    Undo-WinUndoTweak -WhatIf
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    param(
        [string]$File,
        [string]$JournalPath = (Get-DefaultJournalPath)
    )
    if (-not $File) {
        $latest = Get-WinUndoJournal -JournalPath $JournalPath | Select-Object -First 1
        if (-not $latest) { throw "No journal found in $JournalPath. Nothing to undo." }
        $File = $latest.File
    }
    $j = Get-Content -LiteralPath $File -Raw | ConvertFrom-Json
    # Walk backwards so later changes to the same value unwind first.
    $entries = @($j.Entries)
    [array]::Reverse($entries)
    foreach ($e in $entries) {
        $target = "$($e.TweakId): $($e.Path) [$($e.Name)]"
        if (-not $PSCmdlet.ShouldProcess($target, 'Restore')) { continue }
        if ($e.CreatedKey) {
            Remove-RegKey -Path $e.CreatedKey
        } elseif ($e.Existed) {
            Write-RegValue -Path $e.Path -Name $e.Name -Type $e.OldType -Value $e.OldValue
        } else {
            Remove-RegValue -Path $e.Path -Name $e.Name
        }
    }
    if (-not $WhatIfPreference) {
        $used = $File + '.undone'
        Move-Item -LiteralPath $File -Destination $used -Force
        [pscustomobject]@{ Restored = $entries.Count; Journal = $used }
    }
}

Export-ModuleMember -Function Get-WinUndoTweak, Test-WinUndoTweak, Invoke-WinUndoTweak, Undo-WinUndoTweak, Get-WinUndoJournal
