
# ============================================================
# Ridbowt Drift Clock - Build Script
# Requires PowerShell 7+
# ============================================================

$ErrorActionPreference = 'Stop'

# ============================================================
# TOOL PATHS
# ============================================================

$FpcResPath = 'C:\lazarus\fpc\3.2.2\bin\x86_64-win64\fpcres.exe'
$LazBuildPath = 'C:\lazarus\lazbuild.exe'

# ============================================================
# PROJECT PATHS
# ============================================================

$ProjectDir = $PSScriptRoot

$ProjectFile = Join-Path $ProjectDir 'RidbowtDriftClock.lpi'
$ExeFile = Join-Path $ProjectDir 'RidbowtDriftClock.exe'

$VersionRcFile = Join-Path $ProjectDir 'version.rc'
$VersionResFile = Join-Path $ProjectDir 'version.res'

$FontsRcFile = Join-Path $ProjectDir 'fonts.rc'
$FontsResFile = Join-Path $ProjectDir 'fonts.res'

$ReleaseDir = Join-Path $ProjectDir 'build\release'
$ScrFile = Join-Path $ReleaseDir 'RidbowtDriftClock.scr'

# ============================================================
# REQUIRE POWERSHELL 7
# ============================================================

if ($PSVersionTable.PSVersion.Major -lt 7) {
    Write-Host 'ERROR: PowerShell 7 or newer is required.' -ForegroundColor Red
    Write-Host 'Download: https://aka.ms/powershell'
    exit 1
}

# ============================================================
# VALIDATE FILES
# ============================================================

$RequiredFiles = @(
    $ProjectFile,
    $VersionRcFile,
    $FontsRcFile,
    (Join-Path $ProjectDir 'dseg7-classic-latin-700-normal.ttf'),
    (Join-Path $ProjectDir 'NotoSans-SemiBold.ttf'),
    (Join-Path $ProjectDir 'LICENSES\DSEG7\OFL.txt'),
    (Join-Path $ProjectDir 'LICENSES\NotoSans\OFL.txt')
)

foreach ($File in $RequiredFiles) {
    if (-not (Test-Path -LiteralPath $File -PathType Leaf)) {
        throw "Required file not found: $File"
    }
}

foreach ($Tool in @($FpcResPath, $LazBuildPath)) {
    if (-not (Test-Path -LiteralPath $Tool -PathType Leaf)) {
        throw "Build tool not found: $Tool"
    }
}

# ============================================================
# COMPILE VERSION RESOURCE
# ============================================================

Write-Host ''
Write-Host '[1/4] Compiling version resource...' -ForegroundColor Cyan

& $FpcResPath -of res $VersionRcFile -o $VersionResFile

if ($LASTEXITCODE -ne 0) {
    throw 'Version resource compilation failed.'
}

# ============================================================
# COMPILE FONTS AND LICENSES
# ============================================================

Write-Host ''
Write-Host '[2/4] Compiling fonts and license resources...' -ForegroundColor Cyan

& $FpcResPath -of res $FontsRcFile -o $FontsResFile

if ($LASTEXITCODE -ne 0) {
    throw 'Fonts resource compilation failed.'
}

# ============================================================
# BUILD LAZARUS PROJECT
# ============================================================

Write-Host ''
Write-Host '[3/4] Building Lazarus project...' -ForegroundColor Cyan

Push-Location $ProjectDir

try {
    & $LazBuildPath --build-all --opt="-g-" --opt="-Xs" $ProjectFile

    if ($LASTEXITCODE -ne 0) {
        throw 'Lazarus compilation failed.'
    }
}
finally {
    Pop-Location
}

if (-not (Test-Path -LiteralPath $ExeFile -PathType Leaf)) {
    throw "Compiled executable not found: $ExeFile"
}

# ============================================================
# CREATE SCREENSAVER RELEASE FILE
# ============================================================

Write-Host ''
Write-Host '[4/4] Preparing screensaver release...' -ForegroundColor Cyan

New-Item -ItemType Directory -Path $ReleaseDir -Force | Out-Null

Copy-Item -LiteralPath $ExeFile -Destination $ScrFile -Force

if (-not (Test-Path -LiteralPath $ScrFile -PathType Leaf)) {
    throw 'Screensaver release file was not created.'
}

# ============================================================
# COMPLETE
# ============================================================

$SizeMB = [math]::Round((Get-Item $ScrFile).Length / 1MB, 2)

Write-Host ''
Write-Host 'BUILD SUCCESSFUL' -ForegroundColor Green
Write-Host ''
Write-Host "EXE: $ExeFile"
Write-Host "SCR: $ScrFile"
Write-Host "Size: $SizeMB MB"
Write-Host ''
