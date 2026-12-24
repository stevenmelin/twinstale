#ifndef GameVersion
#define GameVersion "0.3.0"
#endif
[Setup]
AppId={{6E1B7C52-6F0B-4E0C-9C46-3D1F0E9AE4D1}
AppName=Twins Tale
AppVersion={#GameVersion}
AppPublisher=Steven Melin
DefaultDirName={autopf}\Twins Tale
DefaultGroupName=Twins Tale
UsePreviousGroup=no
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\build\installer
OutputBaseFilename=TwinsTale-Setup
Compression=lzma2
SolidCompression=yes
UninstallDisplayIcon={app}\TwinsTale.exe
[Tasks]
Name: desktopicon; Description: "Create a desktop shortcut"
[Files]
Source: "..\build\windows\TwinsTale.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "README.txt"; DestDir: "{app}"; Flags: ignoreversion
; Tidy up after the game's earlier name when updating an older install
[InstallDelete]
Type: files; Name: "{app}\Everdine.exe"
Type: files; Name: "{autodesktop}\Everdine.lnk"
Type: filesandordirs; Name: "{autoprograms}\Everdine"
[Icons]
Name: "{group}\Twins Tale"; Filename: "{app}\TwinsTale.exe"
Name: "{group}\Read me"; Filename: "{app}\README.txt"
Name: "{autodesktop}\Twins Tale"; Filename: "{app}\TwinsTale.exe"; Tasks: desktopicon
[Run]
Filename: "{app}\TwinsTale.exe"; Description: "Play Twins Tale"; Flags: nowait postinstall skipifsilent
