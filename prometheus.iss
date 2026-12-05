#define MyAppName "Prometheus"
#define MyAppVersion "26.0.4"

#define MyAppPublisher "the prometheus development team"
#define MyAppURL "https://www.stickbear.me/prometheus"
#define MyAppExeName "mushclient.exe"
#define MyAppDescription "the prometheus sound pack"

[Setup]
; Application identity
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}/issues
AppUpdatesURL={#MyAppURL}/releases
AppComments={#MyAppDescription}

; Installation settings
DefaultDirName={sd}\{#MyAppName}
DefaultGroupName={#MyAppName}
AllowNoIcons=yes
DisableProgramGroupPage=no

; Output settings
OutputDir=.
OutputBaseFilename=Prometheus_soundpack_{#MyAppVersion}
UninstallDisplayIcon={app}\{#MyAppExeName}

; Compression
Compression=lzma2/ultra64
SolidCompression=yes
LZMAUseSeparateProcess=yes
LZMANumBlockThreads=4

; Privileges (no admin required for per-user install)
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog

; Modern installer appearance
WizardStyle=modern
WizardSizePercent=100

; Windows version requirements
MinVersion=10.0

; Uninstaller settings
UninstallDisplayName={#MyAppName}
CreateUninstallRegKey=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[InstallDelete]
; The old updater (removed in 26.0.1, replaced by PrometheusUpdater.exe in 26.0.2).
Type: files; Name: "{app}\mushclient\updater\Update.exe"
Type: files; Name: "{app}\mushclient\updater\7za.exe"
Type: files; Name: "{app}\mushclient\updater\Update.ini"
Type: files; Name: "{app}\mushclient\updater\version.info"
Type: dirifempty; Name: "{app}\mushclient\updater"

[Files]
	Source: "prometheus\*"; DestDir: "{app}\mushclient"; Excludes: "Config.txt"; Flags: ignoreversion recursesubdirs createallsubdirs
  Source: "prometheus\logs\*"; DestDir: "{app}\mushclient\logs"; Flags: onlyifdoesntexist ignoreversion recursesubdirs createallsubdirs
  Source: "changelog.html"; DestDir: "{app}"; Flags: ignoreversion
Source: "C:\code\git-src\prometheus-release-tool\release-builds\build.info"; DestDir: "{app}\mushclient"; Flags: ignoreversion

[Icons]
; Start Menu shortcuts
Name: "{group}\{#MyAppName}"; Filename: "{app}\mushclient\{#MyAppExeName}"; Comment: "{#MyAppDescription}"
Name: "{group}\{cm:UninstallProgram,{#MyAppName}}"; Filename: "{uninstallexe}"

; Desktop shortcut (optional)
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\mushclient\{#MyAppExeName}"; Tasks: desktopicon; Comment: "{#MyAppDescription}"


[Run]
; Option to launch after installation
Filename: "{app}\mushclient\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent
Filename: "{app}\changelog.html"; Description: "read the changelog"; Flags: nowait shellexec postinstall skipifsilent
; Filename: "{app}\readme.html"; Description: "read the documentation"; Flags: nowait shellexec postinstall skipifsilent
[Registry]
; Register application path
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\App Paths\{#MyAppExeName}"; ValueType: string; ValueName: ""; ValueData: "{app}\{#MyAppExeName}"; Flags: uninsdeletekey

[Code]
function InitializeSetup(): Boolean;
begin
  Result := True;
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
  begin
    // Post-installation tasks
  end;
end;

[UninstallDelete]
; Clean up any cached files
Type: files; Name: "{app}\mushclient\worlds\plugins\state\*.xml"
Type: files; Name: "{app}\mushclient\worlds\plugins\*.xml"
Type: dirifempty; Name: "{app}\mushclient\worlds\plugins\state"
Type: dirifempty; Name: "{app}\mushclient\worlds\plugins"
Type: dirifempty; Name: "{app}\mushclient\worlds"
Type: dirifempty; Name: "{app}\mushclient"
Type: dirifempty; Name: "{app}"