; Independent Harbor Windows installer. Build with build-installer.ps1.
#ifndef PayloadDir
  #error PayloadDir must name a staged distribution
#endif
#ifndef OutputDir
  #error OutputDir must name the installer output directory
#endif
#ifndef AppVersion
  #error AppVersion must come from the workspace version
#endif
[Setup]
AppId=io.durtyrobbin.harbor-pdf
AppName=Harbor PDF
AppVersion={#AppVersion}
AppPublisher=Harbor contributors
AppPublisherURL=https://github.com/durtyrobbin/harbor-pdf
AppSupportURL=https://github.com/durtyrobbin/harbor-pdf/issues
DefaultDirName={localappdata}\Programs\Harbor\Harbor-PDF
DefaultGroupName=Harbor
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
UninstallDisplayName=Harbor PDF
UninstallDisplayIcon={app}\Harbor.ico
SetupIconFile=..\..\assets\harbor\icon.ico
OutputDir={#OutputDir}
OutputBaseFilename=Harbor-PDF-{#AppVersion}-windows-x64-setup
Compression=lzma2/fast
SolidCompression=yes
WizardStyle=modern
CloseApplications=no
RestartApplications=no
ChangesAssociations=yes
[Tasks]
Name: desktopicon; Description: "Create a desktop shortcut"; Flags: checkedonce
Name: printcraft; Description: "Set up the PrintCraft PDF printer for Revit (administrator approval; downloads PDF24 if needed)"
[Files]
Source: "{#PrinterSetup}"; Flags: dontcopy
Source: "setup-printcraft-printer.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#PayloadDir}\*"; Excludes: "Harbor-Printer-Setup.exe"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
[Icons]
Name: "{group}\Harbor PDF"; Filename: "{app}\Harbor-PDF.exe"; WorkingDir: "{app}"; IconFilename: "{app}\Harbor.ico"; AppUserModelID: "io.durtyrobbin.harbor-pdf"
Name: "{autodesktop}\Harbor PDF"; Filename: "{app}\Harbor-PDF.exe"; WorkingDir: "{app}"; IconFilename: "{app}\Harbor.ico"; AppUserModelID: "io.durtyrobbin.harbor-pdf"; Tasks: desktopicon
[Registry]
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\App Paths\Harbor-PDF.exe"; ValueType: string; ValueName: ""; ValueData: "{app}\Harbor-PDF.exe"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\App Paths\Harbor-PDF.exe"; ValueType: string; ValueName: "Path"; ValueData: "{app}"
; No wildcard UninstallDelete: user-created settings, recovery and documents remain.

[Code]
function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Code: Integer;
begin
  Result := '';
  if not WizardIsTaskSelected('printcraft') then Exit;
  ExtractTemporaryFile('Harbor-Printer-Setup.exe');
  if not ShellExec('runas', ExpandConstant('{tmp}\Harbor-Printer-Setup.exe'),
                   '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART', '', SW_SHOWNORMAL,
                   ewWaitUntilTerminated, Code) then
    Result := 'Printer setup could not start: ' + SysErrorMessage(Code)
  else if Code <> 0 then
    Result := Format('Printer setup did not finish (code %d). Check the PDF24 printer or return to the task list to install the viewer only.', [Code]);
end;
