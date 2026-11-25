[CmdletBinding()]
param(
    [string] $OutputDirectory,

    [string] $Manifest
)

$ErrorActionPreference = 'Stop'

$usingPublicDirectory = $false
if (-not $PSBoundParameters.ContainsKey('OutputDirectory')) {
    $OutputDirectory = Join-Path $PSScriptRoot 'generated'
    if ($OutputDirectory -notmatch '^[\x21-\x7E]+$') {
        if ([string]::IsNullOrWhiteSpace($env:PUBLIC)) {
            throw 'The script path contains spaces or non-ASCII characters, and the public user directory is unavailable. Use -OutputDirectory to choose a suitable path.'
        }
        $OutputDirectory = Join-Path $env:PUBLIC 'AFI_SVG_Autotest'
        $usingPublicDirectory = $true
    }
}

if (-not $PSBoundParameters.ContainsKey('Manifest')) {
    $Manifest = Get-Clipboard -Raw
}

try {
    $data = ConvertFrom-Json -InputObject $Manifest
} catch {
    throw "Invalid autotest manifest. Copy it using the Eden 'Generate SVG autotest' action. $($_.Exception.Message)"
}

if ($data -isnot [array] -or $data.Count -ne 3 -or
    $data[0] -isnot [string] -or $data[0] -cne 'AFI_SVG_AUTOTEST' -or
    ($data[1] -isnot [int] -and $data[1] -isnot [long] -and $data[1] -isnot [double]) -or $data[1] -ne 1 -or
    $data[2] -isnot [array] -or $data[2].Count -eq 0) {
    throw 'Invalid or unsupported autotest manifest.'
}

$worlds = @($data[2])
$seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
foreach ($world in $worlds) {
    if ($world -isnot [string] -or $world -cnotmatch '^[A-Za-z_][A-Za-z0-9_]*$' -or $world.Length -gt 120) {
        throw "Invalid world class name: $world"
    }
    if (-not $seen.Add($world)) {
        throw "Duplicate world class name: $world"
    }
}

$worlds = @($worlds | Where-Object { $_ -ine 'VR' })
if ($worlds.Count -eq 0) {
    throw 'No worlds to export after excluding VR.'
}

$outputPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)
if ($outputPath -notmatch '^[\x21-\x7E]+$') {
    throw 'The output path must contain only ASCII characters and no spaces; Arma may not open the autotest config otherwise.'
}
if ($PSBoundParameters.ContainsKey('OutputDirectory') -and (Test-Path -LiteralPath $outputPath)) {
    throw "Output directory already exists: $outputPath. Choose a new directory."
}

$missionTemplate = Join-Path $PSScriptRoot 'mission.sqm'
$initTemplate = Join-Path $PSScriptRoot 'init.sqf'
foreach ($template in @($missionTemplate, $initTemplate)) {
    if (-not (Test-Path -LiteralPath $template -PathType Leaf)) {
        throw "Missing mission template: $template"
    }
}

$entries = [System.Collections.Generic.List[string]]::new()
foreach ($i in 0..($worlds.Count - 1)) {
    $missionPath = Join-Path $outputPath ("AFI_SVG.{0}" -f $worlds[$i])
    $entries.Add(("    class TestCase{0:D4}`r`n    {{`r`n        campaign = `"`";`r`n        mission = `"{1}`";`r`n    }};" -f ($i + 1), $missionPath))
}
$config = "class TestMissions`r`n{`r`n" + ($entries -join "`r`n") + "`r`n};`r`n"

if (Test-Path -LiteralPath $outputPath) {
    if ($PSBoundParameters.ContainsKey('OutputDirectory')) {
        throw "Output directory already exists: $outputPath. Choose a new directory."
    }
    $outputItem = Get-Item -LiteralPath $outputPath -Force
    if (-not $outputItem.PSIsContainer -or ($outputItem.Attributes -band [System.IO.FileAttributes]::ReparsePoint)) {
        throw "The generated directory must be a regular directory: $outputPath"
    }

    $directories = [System.Collections.Generic.Stack[string]]::new()
    $directories.Push($outputPath)
    while ($directories.Count -gt 0) {
        $directory = $directories.Pop()
        foreach ($item in Get-ChildItem -LiteralPath $directory -Force) {
            if ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
                throw "Cannot clear the generated directory because it contains a link: $($item.FullName)"
            }
            if ($item.PSIsContainer) {
                $directories.Push($item.FullName)
            }
        }
    }
    if ($usingPublicDirectory) {
        $markerPath = Join-Path $outputPath '.afi-svg-autotest'
        if (-not (Test-Path -LiteralPath $markerPath -PathType Leaf) -or
            [System.IO.File]::ReadAllText($markerPath) -cne 'AFI_SVG_AUTOTEST') {
            throw "Refusing to clear an unrecognized directory: $outputPath. Choose another location with -OutputDirectory."
        }
    }
    Remove-Item -LiteralPath $outputPath -Recurse -Force
}
New-Item -ItemType Directory -Path $outputPath -ErrorAction Stop | Out-Null
if ($usingPublicDirectory) {
    [System.IO.File]::WriteAllText((Join-Path $outputPath '.afi-svg-autotest'), 'AFI_SVG_AUTOTEST')
}
foreach ($world in $worlds) {
    $missionPath = Join-Path $outputPath "AFI_SVG.$world"
    New-Item -ItemType Directory -Path $missionPath -ErrorAction Stop | Out-Null
    Copy-Item -LiteralPath $missionTemplate -Destination (Join-Path $missionPath 'mission.sqm')
    Copy-Item -LiteralPath $initTemplate -Destination (Join-Path $missionPath 'init.sqf')
}
$configPath = Join-Path $outputPath 'autotest.cfg'
[System.IO.File]::WriteAllText($configPath, $config, [System.Text.UTF8Encoding]::new($false))
$launcherParameter = "-autotest=$configPath"
Write-Output "Generated $($worlds.Count) missions."
Write-Output "Launcher parameter: $launcherParameter"
Set-Clipboard -Value $launcherParameter
Write-Output 'Launcher parameter copied to the clipboard.'
