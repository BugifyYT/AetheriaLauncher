; Aetheria Launcher installer
;
; Packs the tree that "cmake --install build --prefix install" produces:
;   iscc AetheriaLauncher.iss
; Another tree or version:
;   iscc /DTree=path\to\install /DAppVer=1.2.0 AetheriaLauncher.iss

#ifndef Tree
  #define Tree "install"
#endif
#ifndef AppVer
  #define AppVer "2.0.0"
#endif
#define AppName "Aetheria Launcher"
#define AppExe "prismlauncher.exe"

[Setup]
; The same id as every earlier version, braces included, so this upgrades in place.
AppId="{{df175f92-0c55-41f0-8c0b-16c18ac42ca4}}"
AppName={#AppName}
AppVersion={#AppVer}
AppVerName={#AppName} {#AppVer}
AppPublisher=Aetheria Contributors
AppPublisherURL=https://github.com/BugifyYT/AetheriaLauncher
AppUpdatesURL=https://github.com/BugifyYT/AetheriaLauncher/releases
VersionInfoVersion={#AppVer}
DefaultDirName={autopf}\{#AppName}
DisableProgramGroupPage=yes
DisableReadyPage=yes
DisableWelcomePage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
OutputDir=installer
OutputBaseFilename=AetheriaLauncher-Setup
SetupIconFile=program_info\prismlauncher.ico
UninstallDisplayIcon={app}\{#AppExe}
WizardStyle=modern
WizardImageFile=program_info\setup\side.bmp,program_info\setup\side@2x.bmp
WizardSmallImageFile=program_info\setup\mark.bmp,program_info\setup\mark@2x.bmp
Compression=lzma2/max
SolidCompression=yes
CloseApplications=yes
RestartApplications=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"

[InstallDelete]
; Program files of earlier versions. Worlds, accounts and settings live in %APPDATA% and are never touched.
Type: files; Name: "{app}\*.dll"
Type: filesandordirs; Name: "{app}\platforms"
Type: filesandordirs; Name: "{app}\styles"
Type: filesandordirs; Name: "{app}\imageformats"
Type: filesandordirs; Name: "{app}\iconengines"
Type: filesandordirs; Name: "{app}\networkinformation"
Type: filesandordirs; Name: "{app}\tls"
Type: filesandordirs; Name: "{app}\qml"
Type: filesandordirs; Name: "{app}\scenes"

[Files]
Source: "{#Tree}\*"; DestDir: "{app}"; Excludes: "*.pdb,portable.txt"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent
; When the launcher updates itself it runs this setup quietly and expects to come back.
Filename: "{app}\{#AppExe}"; Flags: nowait runasoriginaluser; Check: ShouldRelaunch

[Code]
// Versions before 1.1.0 installed themselves as a 32-bit program in "Program Files (x86)", where Windows
// keeps a separate list. Without this, both would stay installed. Their uninstaller only removes program files.
function OldUninstaller: String;
var
  Root, Value: String;
  Names: TArrayOfString;
  I: Integer;
begin
  Result := '';
  Root := 'SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall';
  if RegGetSubkeyNames(HKLM32, Root, Names) then
    for I := 0 to GetArrayLength(Names) - 1 do
      if (Pos('df175f92-0c55-41f0-8c0b-16c18ac42ca4', Lowercase(Names[I])) > 0) and
         RegQueryStringValue(HKLM32, Root + '\' + Names[I], 'UninstallString', Value) then
        Result := RemoveQuotes(Value);
end;

procedure RegisterExtraCloseApplicationsResources;
var
  Old: String;
begin
  Old := OldUninstaller;
  if Old <> '' then
    RegisterExtraCloseApplicationsResource(False, ExtractFilePath(Old) + '{#AppExe}');
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  Old: String;
  Code, Waited: Integer;
begin
  if CurStep <> ssInstall then
    exit;
  Old := OldUninstaller;
  if (Old = '') or not FileExists(Old) then
    exit;
  Log('Removing the 32-bit version: ' + Old);
  if Exec(Old, '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART', '', SW_HIDE, ewWaitUntilTerminated, Code) then begin
    // The uninstaller finishes from a copy of itself, and deletes the original last.
    Waited := 0;
    while FileExists(Old) and (Waited < 30000) do begin
      Sleep(250);
      Waited := Waited + 250;
    end;
  end;
end;

function ShouldRelaunch: Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 1 to ParamCount do
    if CompareText(ParamStr(I), '/RELAUNCH') = 0 then
      Result := WizardSilent;
end;
