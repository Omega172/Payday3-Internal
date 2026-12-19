param(
    [string[]]$Modes = @("release"),
    [string]$Out = "Packages"
)
$ErrorActionPreference = "Stop"
$Repo = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$Out = [System.IO.Path]::GetFullPath($(if ([System.IO.Path]::IsPathRooted($Out)) { $Out } else { Join-Path (Get-Location) $Out }))

$VsEnv = Join-Path $PSScriptRoot "VsEnv.bat"
# Runs cmake inside the Visual Studio environment of the arch (clang-cl needs its SDK and CRT paths).
function Invoke-Cmake([string]$Arch, [string[]]$Arguments) {
    cmd /c "call `"$VsEnv`" $Arch && cmake $($Arguments -join ' ')"
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

Push-Location $Repo
try {
    foreach ($Mode in $Modes) {
        $Folder = if ($Mode -eq "debug") { "Debug" } else { "Release" }
        $Build = Join-Path $Repo "Build\$Folder\x64"
        Write-Host "== $Mode"
        Invoke-Cmake x64 @("--preset", "windows-x64-$Mode", "-DOMEGAWARE_PROXY=version")
        & (Join-Path $PSScriptRoot "RestoreObjectTimes.ps1") -Action Packages
        $BuildArguments = @("--build", "Build/CMake", "--verbose")
        if ($env:OMEGAWARE_DIAGNOSE_BUILD) { $BuildArguments += @("--", "-d", "explain") }
        Invoke-Cmake x64 $BuildArguments
        & (Join-Path $Build "OmegaWareTests\OmegaWareTests.exe")
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

        $Package = Join-Path $Out $Mode
        New-Item -ItemType Directory -Force (Join-Path $Package "Proxy") | Out-Null
        Copy-Item (Join-Path $Build "OmegaWare\Payday3-Internal.dll") $Package
        Copy-Item (Join-Path $Build "OmegaWareProxy\version.dll") (Join-Path $Package "Proxy")
        foreach ($Pdb in @((Join-Path $Build "OmegaWare\Payday3-Internal.pdb"), (Join-Path $Build "OmegaWareProxy\version.pdb"))) {
            if (Test-Path $Pdb) {
                $Target = if ($Pdb -like "*version.pdb") { Join-Path $Package "Proxy" } else { $Package }
                Copy-Item $Pdb $Target
            }
        }
        "Built $Mode on $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') from $(git -C $Repo rev-parse --short HEAD)" | Out-File (Join-Path $Package "BUILD_INFO.txt") -Encoding utf8
    }
}
finally {
    Pop-Location
}
