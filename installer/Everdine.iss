#ifndef GameVersion
#define GameVersion "0.2.0"
#endif
[Setup]
AppId={{6E1B7C52-6F0B-4E0C-9C46-3D1F0E9AE4D1}
AppName=Everdine
AppVersion={#GameVersion}
AppPublisher=Steven Melin
DefaultDirName={autopf}\Everdine
DefaultGroupName=Everdine
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\build\installer
OutputBaseFilename=Everdine-Setup
Compression=lzma2
SolidCompression=yes
UninstallDisplayIcon={app}\Everdine.exe
[Tasks]
Name: desktopicon; Description: "Create a desktop shortcut"
[Files]
Source: "..\build\windows\Everdine.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "README.txt"; DestDir: "{app}"; Flags: ignoreversion
[Icons]
Name: "{group}\Everdine"; Filename: "{app}\Everdine.exe"
Name: "{group}\Read me"; Filename: "{app}\README.txt"
Name: "{autodesktop}\Everdine"; Filename: "{app}\Everdine.exe"; Tasks: desktopicon
[Run]
Filename: "{app}\Everdine.exe"; Description: "Play Everdine"; Flags: nowait postinstall skipifsilent
