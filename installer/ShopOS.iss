; Builds ShopOS-Setup.exe from the Flutter Windows release output.
; Run by .github/workflows/build.yml on windows-latest.

#define MyAppName "ShopOS"
#define MyAppVersion "1.0.0"
#define MyAppPublisher "ShopOS"
#define MyAppExeName "ShopOS.exe"

[Setup]
AppId={{7E2A45C1-9C3B-4E7A-B0D4-2F5C8A1D6E03}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\ShopOS
DefaultGroupName=ShopOS
DisableProgramGroupPage=yes
OutputDir=..\dist
OutputBaseFilename=ShopOS-Setup
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#MyAppExeName}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Shortcuts:"; Flags: unchecked

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\ShopOS"; Filename: "{app}\{#MyAppExeName}"
Name: "{group}\Uninstall ShopOS"; Filename: "{uninstallexe}"
Name: "{autodesktop}\ShopOS"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "Launch ShopOS"; Flags: nowait postinstall skipifsilent
