; Aetheria Launcher Installer Script
; Compile with Inno Setup (https://jrsoftware.org/is.php)
; Run: iscc AetheriaLauncher.iss

#define MyAppName "Aetheria Launcher"
#define MyAppVersion "1.0.0"
#define MyAppPublisher "Aetheria Contributors"
#define MyAppURL "https://github.com/BugifyYT/AetheriaPrivateModpack"
#define MyAppExeName "prismlauncher.exe"

[Setup]
AppId="{{df175f92-0c55-41f0-8c0b-16c18ac42ca4}}"
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}
AppUpdatesURL={#MyAppURL}
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
AllowNoIcons=yes
LicenseFile=
OutputDir=installer
OutputBaseFilename=AetheriaLauncher-Setup
Compression=lzma
SolidCompression=yes
WizardStyle=modern

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
; Main executable
Source: "build\Release\prismlauncher.exe"; DestDir: "{app}"; Flags: ignoreversion

; Qt DLLs
Source: "build\Release\Qt6Core.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "build\Release\Qt6Gui.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "build\Release\Qt6Widgets.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "build\Release\Qt6Network.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "build\Release\Qt6NetworkAuth.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "build\Release\Qt6OpenGL.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "build\Release\Qt6Svg.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "build\Release\Qt6Xml.dll"; DestDir: "{app}"; Flags: ignoreversion

; Supporting DLLs
Source: "build\Release\D3Dcompiler_47.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "build\Release\dxcompiler.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "build\Release\opengl32sw.dll"; DestDir: "{app}"; Flags: ignoreversion

; Qt plugins
Source: "build\Release\platforms\qwindows.dll"; DestDir: "{app}\platforms"; Flags: ignoreversion
Source: "build\Release\iconengines\qsvgicon.dll"; DestDir: "{app}\iconengines"; Flags: ignoreversion
Source: "build\Release\imageformats\qgif.dll"; DestDir: "{app}\imageformats"; Flags: ignoreversion
Source: "build\Release\imageformats\qicns.dll"; DestDir: "{app}\imageformats"; Flags: ignoreversion
Source: "build\Release\imageformats\qico.dll"; DestDir: "{app}\imageformats"; Flags: ignoreversion
Source: "build\Release\imageformats\qjpeg.dll"; DestDir: "{app}\imageformats"; Flags: ignoreversion
Source: "build\Release\imageformats\qsvg.dll"; DestDir: "{app}\imageformats"; Flags: ignoreversion
Source: "build\Release\imageformats\qtga.dll"; DestDir: "{app}\imageformats"; Flags: ignoreversion
Source: "build\Release\imageformats\qtiff.dll"; DestDir: "{app}\imageformats"; Flags: ignoreversion
Source: "build\Release\imageformats\qwbmp.dll"; DestDir: "{app}\imageformats"; Flags: ignoreversion
Source: "build\Release\imageformats\qwebp.dll"; DestDir: "{app}\imageformats"; Flags: ignoreversion
Source: "build\Release\networkinformation\qnetworklistmanager.dll"; DestDir: "{app}\networkinformation"; Flags: ignoreversion
Source: "build\Release\styles\qmodernwindowsstyle.dll"; DestDir: "{app}\styles"; Flags: ignoreversion
Source: "build\Release\tls\qcertonlybackend.dll"; DestDir: "{app}\tls"; Flags: ignoreversion
Source: "build\Release\tls\qschannelbackend.dll"; DestDir: "{app}\tls"; Flags: ignoreversion

; Java jars (JavaCheck, NewLaunch, NewLaunchLegacy)
Source: "build\Release\jars\JavaCheck.jar"; DestDir: "{app}\jars"; Flags: ignoreversion
Source: "build\Release\jars\NewLaunch.jar"; DestDir: "{app}\jars"; Flags: ignoreversion
Source: "build\Release\jars\NewLaunchLegacy.jar"; DestDir: "{app}\jars"; Flags: ignoreversion

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{group}\{cm:UninstallProgram,{#MyAppName}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent