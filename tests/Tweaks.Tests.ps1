BeforeDiscovery {
    $script:Files = Get-ChildItem (Join-Path $PSScriptRoot '..\WinUndo\tweaks') -Filter '*.psd1' | ForEach-Object { @{ Name = $_.Name; Path = $_.FullName } }
}

Describe 'Tweak file <Name>' -ForEach $script:Files {
    BeforeAll {
        $t = Import-PowerShellDataFile -LiteralPath $Path
        $text = Get-Content -LiteralPath $Path -Raw
    }
    It 'has every required field' {
        foreach ($k in 'Id', 'Name', 'Category', 'Summary', 'Why', 'Risk', 'Registry') { $t.ContainsKey($k) | Should -BeTrue -Because "$k is required" }
    }
    It 'uses its file name as the Id' {
        $t.Id | Should -Be ([IO.Path]::GetFileNameWithoutExtension($Name))
        $t.Id | Should -Match '^[a-z0-9]+(-[a-z0-9]+)*$'
    }
    It 'has a known risk level' {
        $t.Risk | Should -BeIn 'Low', 'Medium', 'High'
    }
    It 'has at least one registry entry with safe paths and matching value types' {
        @($t.Registry).Count | Should -BeGreaterThan 0
        foreach ($r in $t.Registry) {
            $r.Path | Should -Match '^HK(CU|LM):\\'
            $r.Type | Should -BeIn 'DWord', 'String', 'QWord'
            if ($r.Type -eq 'String') { $r.Value | Should -BeOfType [string] } else { $r.Value | Should -BeOfType [int] }
        }
    }
    It 'is plain ASCII with no code in it' {
        $text | Should -Not -Match '[^\x00-\x7F]'
        $text | Should -Not -Match '\|\s*Invoke-|iex\b|Invoke-Expression|Start-Process'
    }
}

Describe 'Tweak set' {
    It 'has unique Ids' {
        $ids = Get-ChildItem (Join-Path $PSScriptRoot '..\WinUndo\tweaks') -Filter '*.psd1' | ForEach-Object { (Import-PowerShellDataFile $_.FullName).Id }
        ($ids | Group-Object | Where-Object Count -gt 1) | Should -BeNullOrEmpty
    }
}
