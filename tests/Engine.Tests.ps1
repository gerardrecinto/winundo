Describe 'Engine' {
BeforeAll {
    Import-Module (Join-Path $PSScriptRoot '..\WinUndo\WinUndo.psd1') -Force

    $global:WinUndoFake = @{}
    $global:WinUndoFakeKeys = @()
    Mock -ModuleName WinUndo Read-RegValue {
        $k = "$Path|$Name"
        if ($global:WinUndoFake.ContainsKey($k)) {
            [pscustomobject]@{ KeyExists = $true; Exists = $true; Value = $global:WinUndoFake[$k].Value; Type = $global:WinUndoFake[$k].Type }
        } else {
            [pscustomobject]@{ KeyExists = ($global:WinUndoFakeKeys -contains $Path); Exists = $false; Value = $null; Type = $null }
        }
    }
    Mock -ModuleName WinUndo Write-RegValue {
        $global:WinUndoFake["$Path|$Name"] = @{ Value = $Value; Type = $Type }
        if ($global:WinUndoFakeKeys -notcontains $Path) { $global:WinUndoFakeKeys += $Path }
    }
    Mock -ModuleName WinUndo Remove-RegValue { $global:WinUndoFake.Remove("$Path|$Name") }
    Mock -ModuleName WinUndo Remove-RegKey {
        foreach ($k in @($global:WinUndoFake.Keys)) { if ($k.StartsWith("$Path|")) { $global:WinUndoFake.Remove($k) } }
        $global:WinUndoFakeKeys = @($global:WinUndoFakeKeys | Where-Object { $_ -ne $Path })
    }
    Mock -ModuleName WinUndo Get-FirstMissingKey { if ($global:WinUndoFakeKeys -contains $Path) { $null } else { $Path } }
    Mock -ModuleName WinUndo Test-IsElevated { $false }

    function New-TweakDir {
        $dir = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $null = New-Item -ItemType Directory $dir
        Set-Content (Join-Path $dir 'demo.psd1') @'
@{
    Id = 'demo'; Name = 'Demo'; Category = 'Test'; Summary = 'S.'; Why = 'W.'; Risk = 'Low'
    Registry = @(
        @{ Path = 'HKCU:\Software\Demo'; Name = 'Flag'; Type = 'DWord'; Value = 1 }
        @{ Path = 'HKCU:\Software\Demo\Sub'; Name = ''; Type = 'String'; Value = '' }
    )
}
'@
        Set-Content (Join-Path $dir 'machine.psd1') @'
@{
    Id = 'machine'; Name = 'Machine'; Category = 'Test'; Summary = 'S.'; Why = 'W.'; Risk = 'Medium'
    Registry = @( @{ Path = 'HKLM:\Software\Demo'; Name = 'Flag'; Type = 'DWord'; Value = 1 } )
}
'@
        $dir
    }
}

BeforeEach {
    $global:WinUndoFake = @{}
    $global:WinUndoFakeKeys = @()
    $script:tweaks = New-TweakDir
    $script:journal = Join-Path $TestDrive ('j' + [guid]::NewGuid().ToString('N'))
}

Describe 'Test-WinUndoTweak' {
    It 'reports NotApplied on a clean machine' {
        (Test-WinUndoTweak -Id demo -TweakPath $tweaks).State | Should -Be 'NotApplied'
    }
    It 'reports Applied after apply and Partial when one value drifts' {
        Invoke-WinUndoTweak -Id demo -TweakPath $tweaks -JournalPath $journal -Confirm:$false | Out-Null
        (Test-WinUndoTweak -Id demo -TweakPath $tweaks).State | Should -Be 'Applied'
        $global:WinUndoFake['HKCU:\Software\Demo|Flag'].Value = 0
        (Test-WinUndoTweak -Id demo -TweakPath $tweaks).State | Should -Be 'Partial'
    }
}

Describe 'Invoke-WinUndoTweak' {
    It 'changes nothing and writes no journal with -WhatIf' {
        Invoke-WinUndoTweak -Id demo -TweakPath $tweaks -JournalPath $journal -WhatIf | Out-Null
        (Test-WinUndoTweak -Id demo -TweakPath $tweaks).State | Should -Be 'NotApplied'
        Test-Path $journal | Should -BeFalse
    }
    It 'refuses to run with no target' {
        { Invoke-WinUndoTweak -TweakPath $tweaks -JournalPath $journal } | Should -Throw '*Pick what to apply*'
    }
    It 'refuses HKLM tweaks when not elevated' {
        { Invoke-WinUndoTweak -Id machine -TweakPath $tweaks -JournalPath $journal -Confirm:$false } | Should -Throw '*elevated*'
        Test-Path $journal | Should -BeFalse
    }
    It 'writes a journal that records the old value' {
        $global:WinUndoFake['HKCU:\Software\Demo|Flag'] = @{ Value = 7; Type = 'DWord' }
        $global:WinUndoFakeKeys += 'HKCU:\Software\Demo'
        $r = Invoke-WinUndoTweak -Id demo -TweakPath $tweaks -JournalPath $journal -Confirm:$false
        $j = Get-Content $r.Journal -Raw | ConvertFrom-Json
        ($j.Entries | Where-Object Name -eq 'Flag').OldValue | Should -Be 7
        ($j.Entries | Where-Object Name -eq 'Flag').Existed | Should -BeTrue
    }
}

Describe 'Undo-WinUndoTweak' {
    It 'restores a changed value and its type' {
        $global:WinUndoFake['HKCU:\Software\Demo|Flag'] = @{ Value = 7; Type = 'DWord' }
        $global:WinUndoFakeKeys += 'HKCU:\Software\Demo'
        Invoke-WinUndoTweak -Id demo -TweakPath $tweaks -JournalPath $journal -Confirm:$false | Out-Null
        Undo-WinUndoTweak -JournalPath $journal -Confirm:$false | Out-Null
        $global:WinUndoFake['HKCU:\Software\Demo|Flag'].Value | Should -Be 7
    }
    It 'removes values and keys the tweak created' {
        Invoke-WinUndoTweak -Id demo -TweakPath $tweaks -JournalPath $journal -Confirm:$false | Out-Null
        Undo-WinUndoTweak -JournalPath $journal -Confirm:$false | Out-Null
        $global:WinUndoFake.Count | Should -Be 0
        $global:WinUndoFakeKeys.Count | Should -Be 0
    }
    It 'undoes only the latest apply and marks its journal as used' {
        Invoke-WinUndoTweak -Id demo -TweakPath $tweaks -JournalPath $journal -Confirm:$false | Out-Null
        Start-Sleep -Milliseconds 20
        $global:WinUndoFake['HKCU:\Software\Demo|Flag'].Value = 5
        Invoke-WinUndoTweak -Id demo -TweakPath $tweaks -JournalPath $journal -Confirm:$false | Out-Null
        Undo-WinUndoTweak -JournalPath $journal -Confirm:$false | Out-Null
        $global:WinUndoFake['HKCU:\Software\Demo|Flag'].Value | Should -Be 5
        @(Get-WinUndoJournal -JournalPath $journal).Count | Should -Be 1
    }
    It 'changes nothing with -WhatIf' {
        Invoke-WinUndoTweak -Id demo -TweakPath $tweaks -JournalPath $journal -Confirm:$false | Out-Null
        Undo-WinUndoTweak -JournalPath $journal -WhatIf | Out-Null
        (Test-WinUndoTweak -Id demo -TweakPath $tweaks).State | Should -Be 'Applied'
    }
    It 'says so when there is nothing to undo' {
        { Undo-WinUndoTweak -JournalPath $journal } | Should -Throw '*Nothing to undo*'
    }
}
}
