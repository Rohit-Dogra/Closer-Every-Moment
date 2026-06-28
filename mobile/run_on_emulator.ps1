# Flutter + ADB often fail when the project path has spaces (e.g. "Couple App").
# Maps a drive letter to this folder so install paths have no spaces.
# Usage:
#   .\run_on_emulator.ps1
# After the drive maps, you get a shell on T:\ — then Flutter uses paths without spaces.
# For another device: T:\> flutter run -d <deviceId>
param([string]$Drive = "T")
$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$letter = $Drive.TrimEnd(":").ToUpperInvariant()[0]
$drivePath = "${letter}:"

$existing = subst 2>$null | Select-String "^${letter}:\\"
if ($existing) {
    Write-Host "Drive $drivePath already in use. Run: subst $drivePath /D" -ForegroundColor Yellow
    exit 1
}

Write-Host "Mapping $drivePath -> $root"
cmd /c "subst $drivePath `"$root`""
try {
    Set-Location $drivePath
    flutter run
} finally {
    Set-Location $root
    cmd /c "subst $drivePath /D"
}
