; Machine-wide component launched by the per-user Harbor installer.
[Setup]
AppName=Harbor PDF printer setup
AppVersion={#AppVersion}
AppPublisher=Harbor contributors
PrivilegesRequired=admin
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
CreateAppDir=no
Uninstallable=no
OutputDir={#OutputDir}
OutputBaseFilename=Harbor-Printer-Setup
SetupIconFile=..\..\assets\harbor\icon.ico
CloseApplications=no
RestartApplications=no
SetupLogging=yes
DisableWelcomePage=yes
DisableReadyPage=yes

[Files]
Source: "setup-printcraft-printer.ps1"; Flags: dontcopy

[Code]
function BindPrinter(): Integer;
var
  Code: Integer;
  Args: String;
begin
  Args := '-NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "' +
    ExpandConstant('{tmp}\setup-printcraft-printer.ps1') + '" -UseInstalledBackendOnly';
  if not Exec(ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe'), Args,
              ExpandConstant('{sys}'), SW_HIDE, ewWaitUntilTerminated, Code) then
    RaiseException('Cannot start Windows PowerShell: ' + SysErrorMessage(Code));
  Log(Format('PrintCraft queue setup returned %d.', [Code]));
  Result := Code;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Code: Integer;
  MsiName, Args: String;
begin
  Result := '';
  ExtractTemporaryFile('setup-printcraft-printer.ps1');
  Code := BindPrinter();
  if Code = 20 then begin
    MsiName := 'pdf24-creator-11.36.1-x64.msi';
    try
      DownloadTemporaryFile('https://download.pdf24.org/' + MsiName, MsiName,
        '1ac000e030e8a2dcd56e3f23a905c3b3ffdee18d1a0187472013e3d6eecb5622', nil);
    except
      Result := 'Could not download and verify the PDF24 printer installer: ' + GetExceptionMessage;
      Exit;
    end;
    Args := '/i "' + ExpandConstant('{tmp}\') + MsiName + '" /qn /norestart ' +
      'PRINTERTYPE=ps ADDLOCAL=PDF24Creator,PDFPrinter,PDFPrinterLegacy,Ghostscript,QPDF ' +
      'REGISTERREADER=No ADDOPENWITHPROGIDS=No DESKTOPICONS=No EXTENDSHELLCONTEXTMENU=No FAXPRINTER=No';
    if not Exec(ExpandConstant('{sys}\msiexec.exe'), Args, ExpandConstant('{sys}'),
                SW_HIDE, ewWaitUntilTerminated, Code) then begin
      Result := 'Windows Installer could not start: ' + SysErrorMessage(Code);
      Exit;
    end;
    if (Code <> 0) and (Code <> 3010) then begin
      Result := Format('PDF24 installation returned %d.', [Code]);
      Exit;
    end;
    Code := BindPrinter();
  end;
  if Code <> 0 then
    Result := Format('Could not configure PrintCraft PDF (code %d). Check for pending jobs and confirm the classic PDF24 PostScript printer is installed.', [Code]);
end;
