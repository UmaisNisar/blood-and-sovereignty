# Exports the owner-review build (M14) with the "Windows Owner Review" preset in export_presets.cfg: the custom
# feature `owner_review`, whose project.godot overrides give the game its own user-data folder,
# %APPDATA%\BloodAndSovereignty_OwnerReview (never the normal Godot\app_userdata\Blood & Sovereignty folder).
# Also copies tools/build/owner_review_README.txt next to the .exe as README.txt.
#   powershell -NoProfile -File tools/build/export_owner_review.ps1 [-Godot <console exe>] [-VerifyIn <sandbox dir>]
#   powershell -NoProfile -File tools/build/export_owner_review.ps1 -VerifyFailClosed -VerifyIn <sandbox dir>
# Every run of the game here is headless, with APPDATA set to <sandbox dir>\appdata (verified on a probe export:
# Godot then keeps the game's folder inside the sandbox), and is stopped after TimeoutSeconds. Only the sandbox is read.
# -VerifyIn: after the export, runs the game once and requires exit 0 and the startup line naming the sandbox's
#   review folder.
# -VerifyFailClosed: exports nothing. Copies the exported build into <sandbox dir>\fail_closed with an override.cfg that
#   points the review feature at another folder, runs it, and requires exit 1, the guard's line in that folder's log
#   and no saves or settings there. The copy and that folder are deleted afterwards.
# Exits 0 when everything passed, else 1.
param(
    [string]$Godot = $env:GODOT_BIN,
    [string]$VerifyIn = "",
    [switch]$VerifyFailClosed,
    [int]$TimeoutSeconds = 120
)
$ErrorActionPreference = "Stop"
$root = Resolve-Path (Join-Path $PSScriptRoot "..\..")
$outDir = Join-Path $root "builds\owner_review"
$exeName = "BloodAndSovereignty_OwnerReview"
$exe = Join-Path $outDir "$exeName.exe"
$pck = Join-Path $outDir "$exeName.pck"
$dirName = "BloodAndSovereignty_OwnerReview"
$wrongName = "BaS_OwnerReview_FailClosedCheck"

# Runs `$program` headless for a few frames with APPDATA in the sandbox; the exit code, or -1 after a timeout.
function Invoke-Sandboxed([string]$program, [string]$appdata) {
    New-Item -ItemType Directory -Force -Path $appdata | Out-Null
    $saved = $env:APPDATA
    $env:APPDATA = $appdata
    try {
        $run = Start-Process -FilePath $program -ArgumentList "--headless", "--quit-after", "180" -PassThru
        $null = $run.Handle  # keeps the exit code readable after the process ends
    } finally {
        $env:APPDATA = $saved
    }
    if (-not $run.WaitForExit($TimeoutSeconds * 1000)) {
        Stop-Process -Id $run.Id -Force
        return -1
    }
    return $run.ExitCode
}

if ($VerifyFailClosed) {
    if ([string]::IsNullOrEmpty($VerifyIn) -or -not (Test-Path $exe) -or -not (Test-Path $pck)) {
        Write-Output "FAIL-CLOSED CHECK FAIL: needs -VerifyIn and an exported build in $outDir."
        exit 1
    }
    $copy = Join-Path $VerifyIn "fail_closed"
    $appdata = Join-Path $VerifyIn "appdata"
    $wrongDir = Join-Path $appdata $wrongName
    foreach ($old in @($copy, $wrongDir)) { if (Test-Path $old) { Remove-Item $old -Recurse -Force } }
    New-Item -ItemType Directory -Force -Path $copy | Out-Null
    Copy-Item $exe, $pck $copy
    Set-Content -Path (Join-Path $copy "override.cfg") -Encoding ASCII -Value @(
        "[application]", "", "config/use_custom_user_dir.owner_review=true",
        "config/custom_user_dir_name.owner_review=`"$wrongName`"")
    $code = Invoke-Sandboxed (Join-Path $copy "$exeName.exe") $appdata
    $wrongLog = Join-Path $wrongDir "logs\godot.log"
    $guard = if (Test-Path $wrongLog) { Select-String -Path $wrongLog -SimpleMatch "OWNER_REVIEW guard:" | Select-Object -First 1 } else { $null }
    $leftovers = @("saves", "settings.cfg") | Where-Object { Test-Path (Join-Path $wrongDir $_) }
    $reviewMade = Test-Path (Join-Path $appdata $dirName)
    Remove-Item $copy -Recurse -Force
    if (Test-Path $wrongDir) { Remove-Item $wrongDir -Recurse -Force }
    if ($code -ne 1 -or $null -eq $guard -or $leftovers.Count -gt 0) {
        Write-Output "FAIL-CLOSED CHECK FAIL: exit $code, guard line '$($guard.Line)', left behind: $($leftovers -join ', ')."
        exit 1
    }
    Write-Output "FAIL-CLOSED CHECK OK: exit $code; $($guard.Line.Trim()); no saves or settings written (review folder in the sandbox afterwards: $reviewMade)."
    exit 0
}

if ([string]::IsNullOrEmpty($Godot) -or -not (Test-Path $Godot)) {
    Write-Output "REVIEW EXPORT FAIL: no Godot console executable (set `$env:GODOT_BIN or pass -Godot)."
    exit 1
}
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
foreach ($old in @($exe, $pck)) { if (Test-Path $old) { Remove-Item $old -Force } }
$log = Join-Path $outDir "export.log"
Push-Location $root
$ErrorActionPreference = "Continue"
try {
    & $Godot --headless --path . --export-release "Windows Owner Review" $exe *> $log
    $code = $LASTEXITCODE
} finally {
    Pop-Location
    $ErrorActionPreference = "Stop"
}
if ($code -ne 0 -or -not (Test-Path $exe) -or -not (Test-Path $pck)) {
    Write-Output "REVIEW EXPORT FAIL: Godot exited $code or the files are missing (log: $log)."
    exit 1
}
Copy-Item (Join-Path $PSScriptRoot "owner_review_README.txt") (Join-Path $outDir "README.txt") -Force
Write-Output ("REVIEW EXPORT OK: {0} ({1:N0} bytes), {2} ({3:N0} bytes)" -f $exe, (Get-Item $exe).Length, $pck,
    (Get-Item $pck).Length)
if ([string]::IsNullOrEmpty($VerifyIn)) { exit 0 }

$appdata = Join-Path $VerifyIn "appdata"
$code = Invoke-Sandboxed $exe $appdata
$gameLog = Join-Path $appdata "$dirName\logs\godot.log"
$expected = "OWNER_REVIEW user data: " + ((Join-Path $appdata $dirName) -replace "\\", "/")
$line = if (Test-Path $gameLog) { Select-String -Path $gameLog -SimpleMatch "OWNER_REVIEW user data: " | Select-Object -First 1 } else { $null }
if ($code -ne 0 -or $null -eq $line -or $line.Line.Trim() -ne $expected) {
    Write-Output "REVIEW VERIFY FAIL: exit $code (-1: timed out); expected '$expected', found '$($line.Line)'."
    exit 1
}
Write-Output "REVIEW VERIFY OK: exit $code; $($line.Line.Trim())"
exit 0
