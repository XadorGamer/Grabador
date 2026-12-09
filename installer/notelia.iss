; Instalador de Notelia AI para Windows 10/11 (Inno Setup 6).
; Uso: iscc /DAppVersion=0.1.0 /DSourceDir=..\build\windows\x64\runner\Release installer\notelia.iss
#ifndef AppVersion
  #define AppVersion "0.1.0"
#endif
#ifndef SourceDir
  #define SourceDir "..\build\windows\x64\runner\Release"
#endif

[Setup]
AppId={{6B0E7F1C-5A2B-4C6E-9C1D-4E0A7B9D2F31}
AppName=Notelia AI
AppVersion={#AppVersion}
AppPublisher=Notelia AI
DefaultDirName={autopf}\Notelia AI
DefaultGroupName=Notelia AI
DisableProgramGroupPage=yes
OutputDir=..\dist
OutputBaseFilename=NoteliaAI-Setup-{#AppVersion}-x64
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
PrivilegesRequiredOverridesAllowed=dialog
UninstallDisplayIcon={app}\notelia_ai.exe
; Los datos del usuario (%APPDATA%\ai.notelia\...) NO se borran al desinstalar.

[Languages]
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Notelia AI"; Filename: "{app}\notelia_ai.exe"
Name: "{autodesktop}\Notelia AI"; Filename: "{app}\notelia_ai.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\notelia_ai.exe"; Description: "{cm:LaunchProgram,Notelia AI}"; Flags: nowait postinstall skipifsilent
