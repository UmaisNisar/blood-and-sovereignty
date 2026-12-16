# Integer-scaling check (M4 QA): starts the game windowed at -Resolution, waits, and captures the real
# window's client area into a System.Drawing bitmap with PrintWindow(PW_CLIENTONLY | PW_RENDERFULLCONTENT),
# the window's own composed content from DWM, then stops the game process it started. Analyse the PNG with
# scale_check.py. Not CopyFromScreen: Windows refuses a background script the foreground switch, so a screen
# copy records whatever window happens to cover the game.
#
#   powershell -NoProfile -File tests\m4_playthrough\window_capture.ps1 -Godot <GUI exe> -Resolution 1280x720 -Out <png>
param(
    [Parameter(Mandatory = $true)][string]$Godot,
    [Parameter(Mandatory = $true)][string]$Resolution,
    [Parameter(Mandatory = $true)][string]$Out,
    [string]$Project = '',
    [int]$WaitSeconds = 4
)
$ErrorActionPreference = 'Stop'
if (-not $Project) { $Project = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)) }
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class Win {
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
    [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr value);
    [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr hwnd, out RECT rect);
    [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr hwnd, IntPtr hdc, uint flags);
    [DllImport("user32.dll")] public static extern int GetSystemMetrics(int index);
    [DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr hwnd);
}
'@
# Per-monitor DPI aware (v2), so every size below is in physical pixels.
[Win]::SetProcessDpiAwarenessContext([IntPtr](-4)) | Out-Null

# M13: a scene of its own, never the main scene. Since M13 that is the title, which reads the player's real audio
# settings, and a game started from it could save (tests/m13/flow_title_settings_guard_test.gd). The disposable art
# scene uses the same project window and stretch settings, which is all the scaling check measures.
$game = Start-Process -FilePath $Godot -PassThru -ArgumentList @(
    '--path', "`"$Project`"", '--scene', 'res://tests/art_scene/art_scene.tscn', '--gpu-index', '0',
    '--resolution', $Resolution)
try {
    $hwnd = [IntPtr]::Zero
    for ($i = 0; $i -lt 40 -and $hwnd -eq [IntPtr]::Zero; $i++) {
        Start-Sleep -Milliseconds 250
        $game.Refresh()
        if ($game.HasExited) { break }
        $hwnd = $game.MainWindowHandle
    }
    if ($game.HasExited -or $hwnd -eq [IntPtr]::Zero) { throw "The game window never appeared (project $Project)." }
    Start-Sleep -Seconds $WaitSeconds  # past the 0.6 s first fade-in
    $rect = New-Object Win+RECT
    [Win]::GetClientRect($hwnd, [ref]$rect) | Out-Null
    $width = $rect.Right - $rect.Left
    $height = $rect.Bottom - $rect.Top
    $bitmap = New-Object System.Drawing.Bitmap $width, $height
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $hdc = $graphics.GetHdc()
    $printed = [Win]::PrintWindow($hwnd, $hdc, 3)  # PW_CLIENTONLY | PW_RENDERFULLCONTENT
    $graphics.ReleaseHdc($hdc)
    if (-not $printed) { throw 'PrintWindow failed.' }
    $bitmap.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png)
    $graphics.Dispose()
    $bitmap.Dispose()
    'WINDOW_CAPTURE requested={0} client={1}x{2} screen={3}x{4} window_dpi={5} out={6}' -f $Resolution, `
        $width, $height, [Win]::GetSystemMetrics(0), [Win]::GetSystemMetrics(1), [Win]::GetDpiForWindow($hwnd), $Out
}
finally {
    if (-not $game.HasExited) { Stop-Process -Id $game.Id }
}
