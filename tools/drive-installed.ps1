# Uses the installed launcher the way a new player would, on a real Windows desktop:
# install the modpack, add an offline account, press Play. Leaves screenshots and logs in .\proof.
param([string]$Exe = "$env:ProgramFiles\Aetheria Launcher\prismlauncher.exe", [string]$Version = "2.0.0", [int]$InstallMinutes = 15)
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
  [DllImport("user32.dll")] public static extern IntPtr WindowFromPoint(System.Drawing.Point p);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, System.Text.StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  public static string Name(IntPtr h) { var s = new System.Text.StringBuilder(200); GetClassName(h, s, 200); return h + " " + s; }
  public static string At(int x, int y) { var h = WindowFromPoint(new System.Drawing.Point(x, y)); return Name(h) + " hit " + SendMessage(h, 0x84, IntPtr.Zero, (IntPtr)((y << 16) | (x & 0xffff))); }
}
"@ -ReferencedAssemblies System.Drawing, System.Drawing.Primitives
[Win]::SetProcessDPIAware() | Out-Null

function Say($text) { Write-Host $text; Add-Content proof\steps.txt "$(Get-Date -Format HH:mm:ss) $text" }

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
function Click([int]$x, [int]$y) {
    $c = Client
    if ($x -lt 0) { $x += $c.W }; if ($y -lt 0) { $y += $c.H }
    [Win]::SetCursorPos($c.X + $x - 3, $c.Y + $y) | Out-Null; Start-Sleep -Milliseconds 120
    [Win]::SetCursorPos($c.X + $x, $c.Y + $y) | Out-Null; Start-Sleep -Milliseconds 200
    Say "click $x,$y in $($c.W)x$($c.H) on [$([Win]::At($c.X + $x, $c.Y + $y))], front [$([Win]::Name([Win]::GetForegroundWindow()))], ours $($script:p.MainWindowHandle)"
    [Win]::mouse_event(2, 0, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 60
    [Win]::mouse_event(4, 0, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 2500
}

Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
# Finds a button the way a screen reader does, and clicks it.
function ClickName($name, $seconds = 20, $type = "*") {
    $until = (Get-Date).AddSeconds($seconds)
    do {
        $root = [System.Windows.Automation.AutomationElement]::FromHandle($script:p.MainWindowHandle)
        foreach ($e in $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)) {
            if ($e.Current.Name -like $name -and $e.Current.ControlType.ProgrammaticName -like "*$type" -and $e.Current.IsEnabled -and !$e.Current.IsOffscreen) {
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
    @((Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*", "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*" -ErrorAction SilentlyContinue | Where-Object DisplayName -like "Aetheria*").DisplayVersion)
}

$data = "$env:APPDATA\PrismLauncher"
try {
    OpenLauncher
    Say "Window: $(Client)"
    Shot "first-start"
    ClickName "Modpack"; Shot "modpack-page"
    ClickName "Settings"; Shot "settings-page"
    foreach ($tab in "Java", "Appearance", "Launcher") { ClickName $tab; Shot "settings-$tab" }
    ClickName "Play"

    ClickName "Install"; Start-Sleep 6; Shot "installing"
    $list = "$data\instances\*\aetheria-files.json"
    $until = (Get-Date).AddMinutes($InstallMinutes); $tick = 0
    while (!(Test-Path $list) -and (Get-Date) -lt $until -and !$p.HasExited) { Start-Sleep 5; $tick++; if ($tick % 6 -eq 0) { Shot "installing" } }
    if (!(Test-Path $list)) { Shot "install-failed"; throw "The modpack did not install" }
    Say "Installed: $((Get-ChildItem "$data\instances\*\minecraft\mods\*.jar").Count) mods"
    Start-Sleep 4; Shot "installed-asks-for-player"

    # The account menu opened by itself.
    ClickName "Add Offline Account"; Shot "offline-name"
    [System.Windows.Forms.SendKeys]::SendWait("Friend_01"); Start-Sleep 1; Shot "offline-name-typed"
    [System.Windows.Forms.SendKeys]::SendWait("{ENTER}"); Start-Sleep 2; Shot "ready-to-play"
    ClickName "Play" 20 "Button"
    foreach ($i in 1..12) { Start-Sleep 10; Shot "launching"; if (Get-Process javaw, java -ErrorAction SilentlyContinue) { $java = $true } }
    if (!$java) { throw "Minecraft never started" }
    Say "Minecraft was started"
    Get-CimInstance Win32_Process -Filter "Name like 'java%'" | ForEach-Object { $_.CommandLine.Substring(0, [Math]::Min(300, $_.CommandLine.Length)) }

    # A modpack update: pretend to be on 1.0.3, with one mod missing, one retired mod, and one mod the player added.
    Get-Process prismlauncher, javaw, java -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2
    $root = (Get-Item $list).Directory.FullName; $mods = "$root\minecraft\mods"
    $latest = (Get-Content $list -Raw | ConvertFrom-Json).version
    $missing = (Get-ChildItem $mods -Filter *.jar | Select-Object -First 1).FullName; $wanted = (Get-FileHash $missing).Hash
    Remove-Item $missing
    Set-Content "$mods\retired.jar" "from an earlier pack"; Set-Content "$mods\my-own.jar" "added by the player"
    New-Item -ItemType Directory -Force "$root\minecraft\saves\Keep" | Out-Null; Set-Content "$root\minecraft\saves\Keep\note.txt" "world"
    $json = Get-Content $list -Raw | ConvertFrom-Json; $json.version = "1.0.3"
    $json.files += [pscustomobject]@{ path = "mods/retired.jar"; sha256 = (Get-FileHash "$mods\retired.jar").Hash.ToLower() }
    $json | ConvertTo-Json -Depth 5 | Set-Content $list
    (Get-Content "$root\instance.cfg") -replace '^(ManagedPackVersion(ID|Name))=.*', '$1=1.0.3' | Set-Content "$root\instance.cfg"
    OpenLauncher; Shot "modpack-update-offered"
    ClickName "Update to *"; Shot "modpack-updating"
    $until = (Get-Date).AddMinutes(5)
    while (!(Select-String -Quiet "ManagedPackVersionName=$latest" "$root\instance.cfg") -and (Get-Date) -lt $until) { Start-Sleep 2 }
    Start-Sleep 5; Shot "modpack-updated"
    if (!(Test-Path $missing) -or (Get-FileHash $missing).Hash -ne $wanted) { throw "The missing mod did not come back" }
    if (Test-Path "$mods\retired.jar") { throw "The retired mod is still there" }
    if (!(Test-Path "$mods\my-own.jar") -or !(Test-Path "$root\minecraft\saves\Keep\note.txt")) { throw "The update touched the player's own files" }
    Say "Modpack updated 1.0.3 to $latest, own files kept"

    # A scene made in Blender, or something like it, behind the Play button.
    Get-Process prismlauncher, javaw, java -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2
    python "$PSScriptRoot\make-test-scene.py" "$data\scenes\stone"
    Add-Content "$data\prismlauncher.cfg" "AetheriaScene=stone"
    OpenLauncher; Start-Sleep 3; Shot "scene-3d"
    foreach ($page in "Worlds", "Screenshots", "Modpack") { ClickName $page; Shot "page-$page" }
    if (Select-String -Quiet "Scene model|not available in this build" "$data\logs\*.log") { throw "The 3D scene did not load" }

    # The launcher's own update, against the real release page: act like an old version, take what is published.
    Get-Process prismlauncher, javaw, java -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2
    Say "Installed launcher: $(InstalledVersion)"
    # The published release can carry this same version, so mark the installed one as old: a setup that runs rewrites it.
    Get-ChildItem "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall" |
        Where-Object { $_.GetValue("DisplayName") -like "Aetheria*" } |
        ForEach-Object { Set-ItemProperty $_.PSPath DisplayVersion "1.0.0" }
    $env:AETHERIA_REHEARSE_VERSION = "1.0.0"
    OpenLauncher; $env:AETHERIA_REHEARSE_VERSION = $null
    Shot "launcher-update-offered"
    ClickName "Launcher *"; Shot "launcher-update-panel"
    ClickName "Update launcher"; Start-Sleep 1; Shot "launcher-update-downloading"
    ClickName "Restart and install" 120
    $p.WaitForExit(20000) | Out-Null; if (!$p.HasExited) { throw "The launcher did not make way for its setup" }
    $until = (Get-Date).AddMinutes(3)
    while ("$(InstalledVersion)" -in "", "1.0.0" -and (Get-Date) -lt $until) { Start-Sleep 3 }
    Say "After updating from GitHub: $(InstalledVersion)"
    if ("$(InstalledVersion)" -in "", "1.0.0") { throw "The downloaded setup did not install" }
    Start-Sleep 10

    # And a friend's machine: the published version is there, this setup goes over it and opens the launcher.
    Get-Process prismlauncher -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2
    $s = Start-Process .\AetheriaLauncher-Setup.exe -ArgumentList "/SILENT","/SP-","/NORESTART","/CLOSEAPPLICATIONS","/RELAUNCH" -PassThru
    # Not -Wait: that would also wait for the launcher the setup opens.
    if (!$s.WaitForExit(180000)) { throw "The setup did not finish" }
    Start-Sleep 8; $script:p = Get-Process prismlauncher | Select-Object -First 1
    if (!$p) { throw "The launcher did not come back after its update" }
    WaitForWindow; Shot "back-after-update"
    Say "After this setup on top: $(InstalledVersion), $((Get-ChildItem "$data\instances\*\minecraft\mods\*.jar").Count) mods still there"
    if ("$(InstalledVersion)" -ne $Version) { throw "Expected only $Version to be installed, found $(InstalledVersion)" }
} catch {
    Say "FAILED: $_"; Write-Host "::error::$_"; Shot "failed"; throw
} finally {
    Copy-Item "$data\logs" proof\logs -Recurse -ErrorAction SilentlyContinue
    Copy-Item "$data\instances\*\minecraft\logs" proof\game-logs -Recurse -ErrorAction SilentlyContinue
    Copy-Item "$data\prismlauncher.cfg" proof -ErrorAction SilentlyContinue
}
