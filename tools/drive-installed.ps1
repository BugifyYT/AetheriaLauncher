# Uses the installed launcher the way a new player would, on a real Windows desktop:
# install the modpack, add an offline account, press Play. Leaves screenshots and logs in .\proof.
param([string]$Exe = "$env:ProgramFiles\Aetheria Launcher\prismlauncher.exe", [string]$Version = "1.1.0", [int]$InstallMinutes = 15)
$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force proof | Out-Null
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public static class Win {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref System.Drawing.Point p);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, int x, int y, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
}
"@ -ReferencedAssemblies System.Drawing, System.Drawing.Primitives
[Win]::SetProcessDPIAware() | Out-Null

$script:n = 0
function Shot($name) {
    $script:n++
    $b = [System.Windows.Forms.SystemInformation]::VirtualScreen
    $img = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    $g = [System.Drawing.Graphics]::FromImage($img)
    $g.CopyFromScreen($b.X, $b.Y, 0, 0, $img.Size)
    $img.Save((Join-Path $PWD ("proof\{0:d2}-{1}.png" -f $script:n, $name)))
    $g.Dispose(); $img.Dispose()
}
function Client {
    $script:p.Refresh()
    $r = New-Object Win+RECT; [Win]::GetClientRect($script:p.MainWindowHandle, [ref]$r) | Out-Null
    $o = New-Object System.Drawing.Point 0, 0; [Win]::ClientToScreen($script:p.MainWindowHandle, [ref]$o) | Out-Null
    [pscustomobject]@{ X = $o.X; Y = $o.Y; W = $r.R; H = $r.B }
}
# Negative values count from the right or bottom edge.
function Click($x, $y) {
    $c = Client
    if ($x -lt 0) { $x += $c.W }; if ($y -lt 0) { $y += $c.H }
    [Win]::SetCursorPos($c.X + $x - 3, $c.Y + $y) | Out-Null; Start-Sleep -Milliseconds 120
    [Win]::SetCursorPos($c.X + $x, $c.Y + $y) | Out-Null; Start-Sleep -Milliseconds 200
    [Win]::mouse_event(2, 0, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 60
    [Win]::mouse_event(4, 0, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 2500
}

Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
# Finds a button the way a screen reader does, and clicks it.
function ClickName($name, $seconds = 20) {
    $until = (Get-Date).AddSeconds($seconds)
    do {
        $root = [System.Windows.Automation.AutomationElement]::FromHandle($script:p.MainWindowHandle)
        foreach ($e in $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)) {
            if ($e.Current.Name -like $name -and $e.Current.IsEnabled -and !$e.Current.IsOffscreen) {
                $r = $e.Current.BoundingRectangle; $c = Client
                Click ([int]($r.X + $r.Width / 2 - $c.X)) ([int]($r.Y + $r.Height / 2 - $c.Y)); return
            }
        }
        Start-Sleep 1
    } while ((Get-Date) -lt $until)
    throw "No button called $name"
}
function OpenLauncher {
    $script:p = Start-Process $Exe -PassThru
    WaitForWindow
}
function WaitForWindow {
    foreach ($i in 1..40) { Start-Sleep 1; $p.Refresh(); if ($p.HasExited) { throw "The launcher closed itself, code $($p.ExitCode)" }; if ($p.MainWindowHandle -ne 0) { break } }
    Start-Sleep 6
    [Win]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
}
function InstalledVersion {
    (Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*", "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*" -ErrorAction SilentlyContinue | Where-Object DisplayName -like "Aetheria*").DisplayVersion
}

$data = "$env:APPDATA\PrismLauncher"
try {
    OpenLauncher
    "Window: $(Client)"
    Shot "first-start"
    Click 145 25; Start-Sleep 1; Shot "modpack-page"
    Click 212 25; Start-Sleep 1; Shot "settings-page"
    Click 78 25; Start-Sleep 1

    Click 140 -80; Start-Sleep 8; Shot "installing"
    $list = "$data\instances\*\aetheria-files.json"
    $until = (Get-Date).AddMinutes($InstallMinutes); $tick = 0
    while (!(Test-Path $list) -and (Get-Date) -lt $until -and !$p.HasExited) { Start-Sleep 5; $tick++; if ($tick % 6 -eq 0) { Shot "installing" } }
    if (!(Test-Path $list)) { Shot "install-failed"; throw "The modpack did not install" }
    "Installed: $((Get-ChildItem "$data\instances\*\minecraft\mods\*.jar").Count) mods"
    Start-Sleep 4; Shot "installed-asks-for-player"

    # The account panel opened by itself; its second entry is the offline account.
    $c = Client
    Click ($c.W - 330) 132; Shot "offline-name"
    [System.Windows.Forms.SendKeys]::SendWait("Friend_01"); Start-Sleep 1; Shot "offline-name-typed"
    [System.Windows.Forms.SendKeys]::SendWait("{ENTER}"); Start-Sleep 2; Shot "ready-to-play"
    Click 140 -80
    foreach ($i in 1..12) { Start-Sleep 10; Shot "launching"; if (Get-Process javaw, java -ErrorAction SilentlyContinue) { "Java is running"; } }
    Get-CimInstance Win32_Process -Filter "Name like 'java%'" | ForEach-Object { $_.CommandLine.Substring(0, [Math]::Min(300, $_.CommandLine.Length)) }

    # The launcher's own update, against the real release page: act like an old version, take what is published.
    Get-Process prismlauncher, javaw, java -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2
    "Installed launcher: $(InstalledVersion)"
    $env:AETHERIA_REHEARSE_VERSION = "1.0.0"
    OpenLauncher; $env:AETHERIA_REHEARSE_VERSION = $null
    Shot "launcher-update-offered"
    ClickName "Launcher * available"; Shot "launcher-update-panel"
    ClickName "Update launcher"; Start-Sleep 1; Shot "launcher-update-downloading"
    ClickName "Restart and install" 120
    $p.WaitForExit(20000) | Out-Null; if (!$p.HasExited) { throw "The launcher did not make way for its setup" }
    $until = (Get-Date).AddMinutes(3)
    while ((InstalledVersion) -eq $Version -and (Get-Date) -lt $until) { Start-Sleep 3 }
    "After updating from GitHub: $(InstalledVersion)"
    if ((InstalledVersion) -eq $Version) { throw "The downloaded setup did not install" }
    Start-Sleep 10

    # And a friend's machine: the published version is there, this setup goes over it and opens the launcher.
    Get-Process prismlauncher -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2
    $s = Start-Process .\AetheriaLauncher-Setup.exe -ArgumentList "/SILENT","/SP-","/NORESTART","/CLOSEAPPLICATIONS","/RELAUNCH" -Wait -PassThru
    Start-Sleep 8; $script:p = Get-Process prismlauncher | Select-Object -First 1
    if (!$p) { throw "The launcher did not come back after its update" }
    WaitForWindow; Shot "back-after-update"
    "After this setup on top: $(InstalledVersion), $((Get-ChildItem "$data\instances\*\minecraft\mods\*.jar").Count) mods still there"
} finally {
    Copy-Item "$data\logs" proof\logs -Recurse -ErrorAction SilentlyContinue
    Copy-Item "$data\instances\*\minecraft\logs" proof\game-logs -Recurse -ErrorAction SilentlyContinue
    Copy-Item "$data\prismlauncher.cfg" proof -ErrorAction SilentlyContinue
}
