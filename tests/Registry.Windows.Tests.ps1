BeforeDiscovery {
    $script:OnWindows = ($env:OS -eq 'Windows_NT')
}

Describe 'Real registry round trip' -Skip:(-not $script:OnWindows) {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot '..\WinUndo\WinUndo.psd1') -Force
        $script:Root = 'HKCU:\Software\WinUndoCI'
        function Get-Snapshot([string[]]$Targets) {
            foreach ($t in $Targets) {
                $path, $name = $t -split '\|', 2
                $keyExists = Test-Path -LiteralPath $path
                $value = $null; $kind = $null; $exists = $false
                if ($keyExists) {
                    $key = Get-Item -LiteralPath $path
                    if ($key.GetValueNames() -contains $name) {
                        $exists = $true
                        $value = $key.GetValue($name, $null, 'DoNotExpandEnvironmentNames')
                        $kind = [string]$key.GetValueKind($name)
                    }
                }
                '{0}|{1}|{2}|{3}|{4}' -f $t, $keyExists, $exists, $value, $kind
            }
        }
    }
    AfterAll {
        Remove-Item -LiteralPath $script:Root -Recurse -Force -ErrorAction SilentlyContinue
    }

    It 'restores existing values, new values, new keys, and the default value exactly' {
        $dir = Join-Path $TestDrive 'sandbox'
        $null = New-Item -ItemType Directory $dir
        Set-Content (Join-Path $dir 'sandbox.psd1') @"
@{
    Id = 'sandbox'; Name = 'Sandbox'; Category = 'Test'; Summary = 'S.'; Why = 'W.'; Risk = 'Low'
    Registry = @(
        @{ Path = '$script:Root'; Name = 'Existing'; Type = 'DWord'; Value = 1 }
        @{ Path = '$script:Root'; Name = 'Fresh'; Type = 'String'; Value = 'on' }
        @{ Path = '$script:Root\New\Deep'; Name = ''; Type = 'String'; Value = '' }
    )
}
"@
        $null = New-Item -Path $script:Root -Force
        $null = New-ItemProperty -LiteralPath $script:Root -Name 'Existing' -PropertyType DWord -Value 3
        $targets = @("$script:Root|Existing", "$script:Root|Fresh", "$script:Root\New\Deep|", "$script:Root\New|")
        $before = Get-Snapshot $targets

        $journal = Join-Path $TestDrive 'journal'
        Invoke-WinUndoTweak -Id sandbox -TweakPath $dir -JournalPath $journal -Confirm:$false | Out-Null
        (Test-WinUndoTweak -Id sandbox -TweakPath $dir).State | Should -Be 'Applied'
        (Get-ItemPropertyValue -LiteralPath $script:Root -Name 'Existing') | Should -Be 1
        Test-Path -LiteralPath "$script:Root\New\Deep" | Should -BeTrue

        Undo-WinUndoTweak -JournalPath $journal -Confirm:$false | Out-Null
        Get-Snapshot $targets | Should -Be $before
        (Test-WinUndoTweak -Id sandbox -TweakPath $dir).State | Should -Be 'NotApplied'
    }

    It 'applies and undoes every shipped tweak without leaving a trace' {
        $all = Get-WinUndoTweak | Where-Object { $_.Registry.Path -notlike 'HKLM:*' }
        $targets = $all.Registry | ForEach-Object { "$($_.Path)|$($_.Name)" } | Sort-Object -Unique
        $before = Get-Snapshot $targets

        $journal = Join-Path $TestDrive 'journal-all'
        foreach ($t in $all) {
            Invoke-WinUndoTweak -Id $t.Id -JournalPath $journal -Confirm:$false -WarningAction SilentlyContinue | Out-Null
            Start-Sleep -Milliseconds 5
        }
        (Test-WinUndoTweak | Where-Object { $_.Id -in $all.Id }).State | Should -Not -Contain 'NotApplied'
        foreach ($t in $all) { Undo-WinUndoTweak -JournalPath $journal -Confirm:$false | Out-Null }
        Get-Snapshot $targets | Should -Be $before
    }
}
