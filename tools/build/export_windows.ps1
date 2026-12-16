# Exports the Windows build (M13 plan H8) with the "Windows Desktop" preset in export_presets.cfg.
# Run from anywhere: powershell -NoProfile -File tools/build/export_windows.ps1 [-Out <path>] [-Godot <console exe>]
# Needs $env:GODOT_BIN (the console executable, CLAUDE.local.md) unless -Godot is given, and the 4.7.2 export
# templates. Prints the .exe and .pck sizes and exits 0, or names the failure and exits 1.
#
# Never launch the exported game from here: it shares the project's user folder, which holds the owner's saves
# and audio settings. QA runs the build only in a renamed project copy (M13 plan H8).
param(
    [string]$Out = "builds/windows/BloodAndSovereignty.exe",
    [string]$Godot = $env:GODOT_BIN
)
$ErrorActionPreference = "Stop"
$root = Resolve-Path (Join-Path $PSScriptRoot "..\..")
if ([string]::IsNullOrEmpty($Godot) -or -not (Test-Path $Godot)) {
    Write-Output "EXPORT FAIL: no Godot console executable (set `$env:GODOT_BIN or pass -Godot)."
    exit 1
}
$outPath = if ([System.IO.Path]::IsPathRooted($Out)) { $Out } else { Join-Path $root $Out }
$outDir = Split-Path $outPath -Parent
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$pckPath = [System.IO.Path]::ChangeExtension($outPath, ".pck")
# Only this build's own two files are replaced, so a stale one can't pass for a fresh export.
foreach ($old in @($outPath, $pckPath)) { if (Test-Path $old) { Remove-Item $old -Force } }

$log = Join-Path $outDir "export.log"
Push-Location $root
# Godot writes its log to stderr; Windows PowerShell would turn that into errors, so it goes to a file.
$ErrorActionPreference = "Continue"
try {
    & $Godot --headless --path . --export-release "Windows Desktop" $outPath *> $log
    $code = $LASTEXITCODE
} finally {
    Pop-Location
    $ErrorActionPreference = "Stop"
}
$errors = @(Select-String -Path $log -Pattern "^ERROR|SCRIPT ERROR" | ForEach-Object { $_.Line })
foreach ($line in $errors) { Write-Output "  $line" }
if ($code -ne 0) {
    Write-Output "EXPORT FAIL: Godot exited $code (log: $log)."
    exit 1
}
foreach ($file in @($outPath, $pckPath)) {
    if (-not (Test-Path $file)) {
        Write-Output "EXPORT FAIL: $file was not written."
        exit 1
    }
}
$exeSize = (Get-Item $outPath).Length
$pckSize = (Get-Item $pckPath).Length
Write-Output ("EXPORT OK: {0} ({1:N0} bytes), {2} ({3:N0} bytes); {4} error line(s) in {5}" -f $outPath, $exeSize,
    $pckPath, $pckSize, $errors.Count, $log)
exit 0
