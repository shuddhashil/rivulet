; Builds dist\RivuletSetup.exe: run  ISCC installer\rivulet.iss  after  cargo build --release
; Installs for the current user only (no admin prompt), into a folder the app can write its settings to.

#define Version "0.5.0"

[Setup]
AppId={{B8CF3FCF-1B0B-45E2-AB31-6F1D58C537C1}
AppName=Rivulet
AppVersion={#Version}
AppPublisher=Rivulet
DefaultDirName={localappdata}\Programs\Rivulet
PrivilegesRequired=lowest
DisableDirPage=yes
DisableProgramGroupPage=yes
DisableReadyPage=yes
WizardStyle=modern
OutputDir=..\dist
OutputBaseFilename=RivuletSetup
UninstallDisplayIcon={app}\rivulet.exe
UninstallDisplayName=Rivulet
Compression=lzma2
SolidCompression=yes

[Files]
Source: "..\target\release\rivulet.exe"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{userprograms}\Rivulet"; Filename: "{app}\rivulet.exe"; WorkingDir: "{app}"

[Run]
; no choices to make: Rivulet sets up its own start-at-login the moment it runs
Filename: "{app}\rivulet.exe"; Flags: nowait

[UninstallRun]
Filename: "schtasks.exe"; Parameters: "/Delete /TN Rivulet /F"; Flags: runhidden; RunOnceId: "login"

[UninstallDelete]
Type: filesandordirs; Name: "{app}"

[Messages]
FinishedLabel=Rivulet is installed and running.%n%nIt starts by itself every time you sign in. To remove it, run this installer again, or use Settings > Apps.

[Code]
{ Running the installer again on a PC that already has Rivulet offers to update it or to uninstall it. }
function InitializeSetup(): Boolean;
var Uninstall: String; Code: Integer;
begin
  Result := True;
  if not WizardSilent and RegQueryStringValue(HKCU, 'Software\Microsoft\Windows\CurrentVersion\Uninstall\{B8CF3FCF-1B0B-45E2-AB31-6F1D58C537C1}_is1', 'UninstallString', Uninstall) then
    case MsgBox('Rivulet is already installed.' + #13#10#13#10 + 'Yes: update or repair it' + #13#10 + 'No: uninstall it' + #13#10 + 'Cancel: leave it as it is', mbConfirmation, MB_YESNOCANCEL) of
      IDNO: begin Exec(RemoveQuotes(Uninstall), '', '', SW_SHOW, ewWaitUntilTerminated, Code); Result := False; end;
      IDCANCEL: Result := False;
    end;
end;

procedure StopRivulet(Args: String);
var Code: Integer;
begin
  if FileExists(ExpandConstant('{app}\rivulet.exe')) then
    Exec(ExpandConstant('{app}\rivulet.exe'), Args, '', SW_HIDE, ewWaitUntilTerminated, Code);
end;

{ An update replaces the exe, so the running copy has to close first. }
function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  StopRivulet('--quit');
  Result := '';
end;

{ Put the icons back where they were before Rivulet, when it saved them; otherwise just close it. }
procedure CurUninstallStepChanged(Step: TUninstallStep);
begin
  if Step = usUninstall then
    if FileExists(ExpandConstant('{app}\state\positions.tsv')) then
      StopRivulet('--undo')
    else
      StopRivulet('--quit');
end;
