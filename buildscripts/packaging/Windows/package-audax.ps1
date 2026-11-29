param([ValidateRange(1, 2147483647)][int]$BuildNumber = 1)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

if ($env:OS -ne 'Windows_NT') {
    throw 'Run this packaging script on Windows.'
}
if ($env:VSCMD_ARG_TGT_ARCH -ne 'x64') {
    throw 'Open the x64 Native Tools Command Prompt for Visual Studio and run this script from there.'
}

$compiler = Get-Command ISCC.exe -ErrorAction SilentlyContinue
$iscc = if ($compiler) { $compiler.Source } else { "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe" }
if (!(Test-Path -LiteralPath $iscc)) {
    throw 'Install Inno Setup 6.3 or newer before building the installer.'
}

function Invoke-Checked {
    param([string]$Program, [string[]]$Arguments)

    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Program exited with code $LASTEXITCODE"
    }
}

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$stage = Join-Path $repoRoot 'build.install'
$artifacts = Join-Path $repoRoot 'build.artifacts'
$jobs = if ($env:CMAKE_BUILD_PARALLEL_LEVEL) { $env:CMAKE_BUILD_PARALLEL_LEVEL } else { '3' }
Push-Location $repoRoot
try {
    Invoke-Checked 'cmake' @(
        '-S', '.', '-B', 'build.release', '-G', 'Ninja',
        '-DAU4_BUILD_MODE=release', '-DMUSE_ENABLE_UNIT_TESTS=OFF', '-DCMAKE_BUILD_TYPE=RelWithDebInfo',
        "-DCMAKE_BUILD_NUMBER=$BuildNumber", "-DCMAKE_INSTALL_PREFIX=$stage"
    )
    Invoke-Checked 'cmake' @('--build', 'build.release', '--parallel', $jobs)
    Invoke-Checked 'cmake' @('--install', 'build.release')

    $exe = Join-Path $stage 'bin\AUDAX.exe'
    $test = Start-Process -FilePath $exe -ArgumentList '--plugin-registration-self-test' -PassThru -Wait
    if ($test.ExitCode -ne 0) {
        throw "AUDAX plugin registration smoke test exited with code $($test.ExitCode)"
    }

    $version = (Get-Item -LiteralPath $exe).VersionInfo.ProductVersion
    $installer = Join-Path $PSScriptRoot 'AUDAX.iss'
    Invoke-Checked $iscc @("/DAudaxVersion=$version", "/DStageDir=$stage", "/O$artifacts", $installer)
    Get-Item -LiteralPath (Join-Path $artifacts 'AUDAX-windows-x64.exe') | Select-Object -ExpandProperty FullName
} finally {
    Pop-Location
}
