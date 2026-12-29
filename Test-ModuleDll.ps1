# Stops a release that would close the game at launch. Used by .github\workflows\release.yml of this repository, also runs on its own.
# The game reads every type of the DLL named in SubModule.xml. When one of them is built on a type of a mod that is not installed, the game
# stops. So that DLL may only refer to a library mod that SubModule.xml requires (DependedModule); an optional one is not enough.
# Code for an optional mod belongs in a second DLL, which is loaded only when that mod is there.
param([Parameter(Mandatory)] [string]$Module)   # the finished module folder

$ErrorActionPreference = 'Stop'
$libraries = @{
    'MCMv5'                    = 'Bannerlord.MBOptionScreen'
    '0Harmony'                 = 'Bannerlord.Harmony'
    'Bannerlord.UIExtenderEx'  = 'Bannerlord.UIExtenderEx'
    'Bannerlord.ButterLib'     = 'Bannerlord.ButterLib'
}

[xml]$xml = Get-Content -LiteralPath (Join-Path $Module 'SubModule.xml') -Raw
$required = @($xml.SelectNodes('/Module/DependedModules/DependedModule') | ForEach-Object { $_.GetAttribute('Id') })
$dlls = @($xml.SelectNodes('/Module/SubModules/SubModule/DLLName') | ForEach-Object { $_.GetAttribute('value') } | Select-Object -Unique)
if (-not $dlls) { throw 'SubModule.xml names no DLL' }

foreach ($bin in Get-ChildItem -LiteralPath (Join-Path $Module 'bin') -Directory) {
    foreach ($dll in $dlls) {
        $path = Join-Path $bin.FullName $dll
        if (-not (Test-Path -LiteralPath $path)) { throw "Missing: $path" }
        foreach ($name in [Reflection.Assembly]::Load([IO.File]::ReadAllBytes($path)).GetReferencedAssemblies().Name) {
            $needs = $libraries[$name]
            if ($needs -and $required -notcontains $needs) { throw "$dll refers to $name, but SubModule.xml does not require $needs. Without it the game stops at launch." }
        }
    }
}
Write-Host "$($dlls -join ', '): every library mod it refers to is required."
