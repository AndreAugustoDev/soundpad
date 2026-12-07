; Inno Setup script for the Windows installer of Soundpad. Run through `task package`, which builds the release first
; and passes the defines below; by hand:
;   iscc /DAppVersion=0.1.0 /DSourceDir=..\..\build\windows\x64\runner\Release /DOutputDir=..\..\build\dist soundpad.iss

#ifndef AppVersion
  #error Pass the version: /DAppVersion=x.y.z
#endif
#ifndef SourceDir
  #define SourceDir "..\..\build\windows\x64\runner\Release"
#endif
#ifndef OutputDir
  #define OutputDir "..\..\build\dist"
#endif

[Setup]
; The id ties upgrades and the uninstaller to this app: never change it.
AppId={{23E1AAEA-F3D4-4001-99DC-ADEFAC1144F1}
AppName=Soundpad
AppVersion={#AppVersion}
AppVerName=Soundpad {#AppVersion}
AppPublisher=io.github.andreaugustodev
VersionInfoVersion={#AppVersion}
DefaultDirName={autopf}\Soundpad
DefaultGroupName=Soundpad
DisableProgramGroupPage=yes
; Installs for the current user without asking for administrator rights; the first page offers all users.
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
WizardStyle=modern dynamic
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\soundpad.exe
LicenseFile=..\..\LICENSE-MIT
OutputDir={#OutputDir}
OutputBaseFilename=soundpad-{#AppVersion}-windows-x64-setup
Compression=lzma2
SolidCompression=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\..\LICENSE-MIT"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\LICENSE-APACHE"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\Soundpad"; Filename: "{app}\soundpad.exe"
Name: "{autodesktop}\Soundpad"; Filename: "{app}\soundpad.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\soundpad.exe"; Description: "{cm:LaunchProgram,Soundpad}"; Flags: nowait postinstall skipifsilent
