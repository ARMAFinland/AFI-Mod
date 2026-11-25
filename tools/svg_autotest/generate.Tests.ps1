$generator = Join-Path $PSScriptRoot 'generate.ps1'

Describe 'SVG autotest generation' {
    BeforeEach {
        Mock Set-Clipboard {}
    }

    It 'uses the default output when launched with PowerShell -File' {
        $scriptDirectory = Join-Path $TestDrive 'file-launch'
        New-Item -ItemType Directory -Path $scriptDirectory | Out-Null
        foreach ($name in @('generate.ps1', 'mission.sqm', 'init.sqf')) {
            Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination $scriptDirectory
        }
        $script = Join-Path $scriptDirectory 'generate.ps1'
        $source = Get-Content -LiteralPath $script -Raw
        $source = $source.Replace('Set-Clipboard -Value $launcherParameter', 'Write-Output $launcherParameter')
        [System.IO.File]::WriteAllText($script, $source)

        $manifest = '[\"AFI_SVG_AUTOTEST\",1,[\"Altis\",\"Enoch\",\"Malden\",\"Stratis\",\"Tanoa\",\"VR\"]]'
        & powershell.exe -NoProfile -NonInteractive -File $script -Manifest $manifest
        $LASTEXITCODE | Should Be 0
        Test-Path -LiteralPath (Join-Path $scriptDirectory 'generated\AFI_SVG.Altis\mission.sqm') | Should Be $true
        Test-Path -LiteralPath (Join-Path $scriptDirectory 'generated\AFI_SVG.VR') | Should Be $false
    }

    It 'defaults to a generated directory beside the script regardless of working directory' {
        $scriptDirectory = Join-Path $TestDrive 'script'
        New-Item -ItemType Directory -Path $scriptDirectory | Out-Null
        foreach ($name in @('generate.ps1', 'mission.sqm', 'init.sqf')) {
            Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination $scriptDirectory
        }

        Push-Location $TestDrive
        try {
            & (Join-Path $scriptDirectory 'generate.ps1') -Manifest '["AFI_SVG_AUTOTEST",1,["Altis"]]'
        } finally {
            Pop-Location
        }

        $output = Join-Path $scriptDirectory 'generated'
        Test-Path -LiteralPath (Join-Path $output 'AFI_SVG.Altis\mission.sqm') | Should Be $true
        $config = Get-Content -LiteralPath (Join-Path $output 'autotest.cfg') -Raw
        $config | Should Match ([regex]::Escape((Join-Path $output 'AFI_SVG.Altis')))
        Set-Content -LiteralPath (Join-Path $output 'stale.txt') -Value 'old data'
        { & (Join-Path $scriptDirectory 'generate.ps1') -Manifest 'invalid' } | Should Throw
        { & (Join-Path $scriptDirectory 'generate.ps1') -Manifest '["AFI_SVG_AUTOTEST",1,["vr"]]' } | Should Throw
        Test-Path -LiteralPath (Join-Path $output 'stale.txt') | Should Be $true

        & (Join-Path $scriptDirectory 'generate.ps1') -Manifest '["AFI_SVG_AUTOTEST",1,["Stratis"]]'
        Test-Path -LiteralPath (Join-Path $output 'stale.txt') | Should Be $false
        Test-Path -LiteralPath (Join-Path $output 'AFI_SVG.Altis') | Should Be $false
        Test-Path -LiteralPath (Join-Path $output 'AFI_SVG.Stratis\mission.sqm') | Should Be $true
        $config = Get-Content -LiteralPath (Join-Path $output 'autotest.cfg') -Raw
        $config | Should Match ([regex]::Escape((Join-Path $output 'AFI_SVG.Stratis')))
        $config | Should Not Match ([regex]::Escape((Join-Path $output 'AFI_SVG.Altis')))
    }

    It 'uses the public folder when the script path has spaces and replaces its own output' {
        $scriptDirectory = Join-Path $TestDrive 'mod with spaces'
        $publicDirectory = Join-Path $TestDrive 'public'
        New-Item -ItemType Directory -Path $scriptDirectory, $publicDirectory | Out-Null
        foreach ($name in @('generate.ps1', 'mission.sqm', 'init.sqf')) {
            Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination $scriptDirectory
        }
        $originalPublic = $env:PUBLIC
        try {
            $env:PUBLIC = $publicDirectory
            $script = Join-Path $scriptDirectory 'generate.ps1'
            & $script -Manifest '["AFI_SVG_AUTOTEST",1,["Altis"]]'
            $output = Join-Path $publicDirectory 'AFI_SVG_Autotest'
            Test-Path -LiteralPath (Join-Path $output 'AFI_SVG.Altis\mission.sqm') | Should Be $true
            Assert-MockCalled Set-Clipboard -Times 1 -Exactly -ParameterFilter {
                $Value -eq ('-autotest=' + (Join-Path $output 'autotest.cfg'))
            }
            & $script -Manifest '["AFI_SVG_AUTOTEST",1,["Stratis"]]'
            Test-Path -LiteralPath (Join-Path $output 'AFI_SVG.Altis') | Should Be $false
            Test-Path -LiteralPath (Join-Path $output 'AFI_SVG.Stratis\mission.sqm') | Should Be $true
        } finally {
            $env:PUBLIC = $originalPublic
        }
    }

    It 'does not clear an unrecognized public fallback directory' {
        $scriptDirectory = Join-Path $TestDrive 'other mod'
        $publicDirectory = Join-Path $TestDrive 'other-public'
        $output = Join-Path $publicDirectory 'AFI_SVG_Autotest'
        New-Item -ItemType Directory -Path $scriptDirectory, $output -Force | Out-Null
        foreach ($name in @('generate.ps1', 'mission.sqm', 'init.sqf')) {
            Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination $scriptDirectory
        }
        Set-Content -LiteralPath (Join-Path $output 'keep.txt') -Value 'keep me'
        $originalPublic = $env:PUBLIC
        try {
            $env:PUBLIC = $publicDirectory
            { & (Join-Path $scriptDirectory 'generate.ps1') -Manifest '["AFI_SVG_AUTOTEST",1,["Altis"]]' } | Should Throw
            (Get-Content -LiteralPath (Join-Path $output 'keep.txt') -Raw).Trim() | Should Be 'keep me'
        } finally {
            $env:PUBLIC = $originalPublic
        }
    }

    It 'generates one mission per world and an absolute autotest list' {
        $output = Join-Path $TestDrive 'output'
        & $generator -OutputDirectory $output -Manifest '["AFI_SVG_AUTOTEST",1,["Altis","vR","Stratis"]]'

        $config = Get-Content -LiteralPath (Join-Path $output 'autotest.cfg') -Raw
        $config | Should Match ([regex]::Escape((Join-Path $output 'AFI_SVG.Altis')))
        $config | Should Match ([regex]::Escape((Join-Path $output 'AFI_SVG.Stratis')))
        ([regex]::Matches($config, 'class TestCase\d+')).Count | Should Be 2
        Test-Path -LiteralPath (Join-Path $output 'AFI_SVG.Altis\mission.sqm') | Should Be $true
        Test-Path -LiteralPath (Join-Path $output 'AFI_SVG.vR') | Should Be $false
        $config | Should Not Match 'AFI_SVG\.vR'
        $init = Get-Content -LiteralPath (Join-Path $output 'AFI_SVG.Stratis\init.sqf') -Raw
        $flags = ($init -replace '(?m)//.*$', '') -replace '\s+', ''
        $flags | Should Match '\[true,false,true,false,true,false\]'
        $init | Should Match 'endMission "END1"'
    }

    It 'copies the exact launcher parameter after generating the config' {
        $output = Join-Path $TestDrive 'clipboard'
        & $generator -OutputDirectory $output -Manifest '["AFI_SVG_AUTOTEST",1,["Altis"]]'
        $expected = '-autotest=' + (Join-Path $output 'autotest.cfg')
        Assert-MockCalled Set-Clipboard -Times 1 -Exactly -ParameterFilter { $Value -eq $expected }
    }

    It 'reports a clipboard failure instead of claiming it was copied' {
        Mock Set-Clipboard { throw 'Clipboard unavailable' }
        $output = Join-Path $TestDrive 'clipboard-failure'
        { & $generator -OutputDirectory $output -Manifest '["AFI_SVG_AUTOTEST",1,["Altis"]]' } | Should Throw 'Clipboard unavailable'
        Test-Path -LiteralPath (Join-Path $output 'autotest.cfg') | Should Be $true
    }

    It 'refuses to clear a generated directory containing a junction' {
        $scriptDirectory = Join-Path $TestDrive 'linked-script'
        $outside = Join-Path $TestDrive 'outside'
        New-Item -ItemType Directory -Path $scriptDirectory, $outside | Out-Null
        foreach ($name in @('generate.ps1', 'mission.sqm', 'init.sqf')) {
            Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination $scriptDirectory
        }
        $script = Join-Path $scriptDirectory 'generate.ps1'
        & $script -Manifest '["AFI_SVG_AUTOTEST",1,["Altis"]]'
        $output = Join-Path $scriptDirectory 'generated'
        $link = Join-Path $output 'link'
        Set-Content -LiteralPath (Join-Path $outside 'keep.txt') -Value 'keep me'
        New-Item -ItemType Junction -Path $link -Target $outside | Out-Null
        try {
            { & $script -Manifest '["AFI_SVG_AUTOTEST",1,["Stratis"]]' } | Should Throw
            Test-Path -LiteralPath (Join-Path $outside 'keep.txt') | Should Be $true
            Test-Path -LiteralPath (Join-Path $output 'AFI_SVG.Altis\mission.sqm') | Should Be $true
        } finally {
            [System.IO.Directory]::Delete($link)
        }
    }

    It 'accepts a single world' {
        $output = Join-Path $TestDrive 'single'
        & $generator -OutputDirectory $output -Manifest '["AFI_SVG_AUTOTEST",1,["Altis"]]'
        Test-Path -LiteralPath (Join-Path $output 'AFI_SVG.Altis\mission.sqm') | Should Be $true
    }

    It 'rejects output paths containing spaces or non-ASCII characters' {
        foreach ($name in @('output with spaces', ("terrain-{0}" -f [char]0xE4))) {
            $output = Join-Path $TestDrive $name
            { & $generator -OutputDirectory $output -Manifest '["AFI_SVG_AUTOTEST",1,["Altis"]]' } | Should Throw
            Test-Path -LiteralPath $output | Should Be $false
        }
    }

    It 'rejects malformed or empty manifests before creating output' {
        foreach ($manifest in @('not json', '["AFI_SVG_AUTOTEST",1,[]]', '["OTHER",1,["VR"]]', '["AFI_SVG_AUTOTEST",true,["VR"]]')) {
            $output = Join-Path $TestDrive 'invalid'
            { & $generator -OutputDirectory $output -Manifest $manifest } | Should Throw
            Test-Path -LiteralPath $output | Should Be $false
        }
    }

    It 'rejects duplicate and unsafe names before creating output' {
        foreach ($manifest in @('["AFI_SVG_AUTOTEST",1,["VR","vr"]]', '["AFI_SVG_AUTOTEST",1,["../VR"]]')) {
            $output = Join-Path $TestDrive 'unsafe'
            { & $generator -OutputDirectory $output -Manifest $manifest } | Should Throw
            Test-Path -LiteralPath $output | Should Be $false
        }
    }

    It 'does not overwrite an existing output directory' {
        $output = Join-Path $TestDrive 'existing'
        New-Item -ItemType Directory -Path $output | Out-Null
        Set-Content -LiteralPath (Join-Path $output 'autotest.cfg') -Value 'keep me'
        { & $generator -OutputDirectory $output -Manifest '["AFI_SVG_AUTOTEST",1,["Altis"]]' } | Should Throw
        (Get-Content -LiteralPath (Join-Path $output 'autotest.cfg') -Raw).Trim() | Should Be 'keep me'
    }
}
