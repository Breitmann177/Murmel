; Murmel-Setup.exe – Inno Setup 6.
; Build:  python packaging\windows\build.py
;         iscc /DVersion=1.2.3 packaging\windows\murmel.iss
; Signed: iscc /DVersion=1.2.3 /DSign "/Smurmelsign=powershell -NoProfile -ExecutionPolicy Bypass -File <repo>\packaging\windows\sign.ps1 $f" packaging\windows\murmel.iss
;
; Installs per user (no administrator rights) into %LOCALAPPDATA%\Programs\Murmel by default.
; Settings and history live in %APPDATA%\Murmel and are never touched by updates.

#ifndef Version
  #define Version "0.0.0"
#endif
#define Dist "..\..\dist"

[Setup]
; Never change AppId: updates and uninstall find the existing installation through it.
AppId={{6F0E2C1A-6B49-4B7E-9C1D-4D7A2B8E5F31}
AppName=Murmel
AppVersion={#Version}
AppVerName=Murmel {#Version}
AppPublisher=Breitmann177
AppPublisherURL=https://github.com/Breitmann177/Murmel
AppSupportURL=https://github.com/Breitmann177/Murmel/issues
AppUpdatesURL=https://github.com/Breitmann177/Murmel/releases
DefaultDirName={autopf}\Murmel
DefaultGroupName=Murmel
DisableProgramGroupPage=yes
DisableWelcomePage=yes
DisableReadyPage=yes
DisableDirPage=no
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
OutputDir={#Dist}
OutputBaseFilename=Murmel-Setup
SetupIconFile=..\..\assets\murmel.ico
UninstallDisplayIcon={app}\murmel.ico
UninstallDisplayName=Murmel
WizardStyle=modern
WizardSizePercent=100
WizardSmallImageFile={#Dist}\wizard\small-55.bmp,{#Dist}\wizard\small-69.bmp,{#Dist}\wizard\small-83.bmp,{#Dist}\wizard\small-110.bmp
WizardImageFile={#Dist}\wizard\large-164.bmp,{#Dist}\wizard\large-205.bmp,{#Dist}\wizard\large-246.bmp,{#Dist}\wizard\large-328.bmp
; Language follows the Windows display language, no question asked:
; German Windows -> German, everything else -> English (first entry in [Languages]).
ShowLanguageDialog=no
LanguageDetectionMethod=uilanguage
Compression=lzma2/max
SolidCompression=yes
; compress in a separate process: the compiler itself stays small (ultra64 ran out of memory)
LZMAUseSeparateProcess=yes
CloseApplications=yes
CloseApplicationsFilter=*.exe,*.dll,*.pyd
RestartApplications=no
VersionInfoVersion={#Version}
VersionInfoProductName=Murmel
VersionInfoProductVersion={#Version}
VersionInfoDescription=Murmel Setup
VersionInfoCompany=Breitmann177
VersionInfoCopyright=MIT License
#ifdef Sign
SignTool=murmelsign
SignedUninstaller=yes
#endif

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "de"; MessagesFile: "compiler:Languages\German.isl"

[CustomMessages]
de.DesktopIcon=Desktop-Verknüpfung erstellen
en.DesktopIcon=Create a desktop shortcut
de.ProgramFilesNeedsAdmin=Dieser Ordner braucht Administratorrechte. Murmel wird ohne Administratorrechte installiert – bitte wähle einen Ordner in deinem Benutzerprofil, zum Beispiel den vorgeschlagenen.
en.ProgramFilesNeedsAdmin=This folder needs administrator rights. Murmel is installed without administrator rights – please choose a folder in your user profile, for example the suggested one.
de.RemoveUserData=Sollen auch deine Murmel-Einstellungen, der Verlauf, das Wörterbuch und die Textbausteine gelöscht werden?%n%n(%1)%n%nGespeicherte Aufnahmen und heruntergeladene Sprachmodelle bleiben erhalten.
en.RemoveUserData=Also delete your Murmel settings, history, dictionary and snippets?%n%n(%1)%n%nSaved recordings and downloaded speech models are kept.
de.FirstStartNote=Beim ersten Start lädt Murmel einmalig das Sprachmodell (etwa 500 MB).
en.FirstStartNote=On the first start Murmel downloads the speech model once (about 500 MB).

[Messages]
de.FinishedLabel=Murmel ist installiert. Halte Strg + Windows-Taste gedrückt, sprich und lass los – der Text erscheint am Cursor.
en.FinishedLabel=Murmel is installed. Hold Ctrl + Windows key, speak and release – the text appears at the cursor.

[InstallDelete]
; Updates: remove the previous program files first, so no outdated modules remain.
; ({app} only contains program files; user data is in %APPDATA%\Murmel.)
Type: filesandordirs; Name: "{app}\Lib"
Type: filesandordirs; Name: "{app}\app"
Type: files; Name: "{app}\*.dll"
Type: files; Name: "{app}\*.pyd"
Type: files; Name: "{app}\*.zip"

[Files]
Source: "{#Dist}\Murmel\*"; DestDir: "{app}"; Flags: recursesubdirs createallsubdirs ignoreversion

[Icons]
Name: "{autoprograms}\Murmel"; Filename: "{app}\Murmel.exe"; Parameters: """{app}\app\main.pyw"""; WorkingDir: "{app}\app"; IconFilename: "{app}\murmel.ico"; AppUserModelID: "Murmel.Dictation"; Comment: "Murmel"
Name: "{autodesktop}\Murmel"; Filename: "{app}\Murmel.exe"; Parameters: """{app}\app\main.pyw"""; WorkingDir: "{app}\app"; IconFilename: "{app}\murmel.ico"; AppUserModelID: "Murmel.Dictation"; Comment: "Murmel"; Check: WantDesktopIcon

[Run]
Filename: "{app}\Murmel.exe"; Parameters: """{app}\app\main.pyw"""; WorkingDir: "{app}\app"; Description: "{cm:LaunchProgram,Murmel}"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
; Files created at runtime inside Murmel's own subfolders (e.g. Python caches).
; Only these subfolders – never the whole {app} folder, in case someone chose an odd folder.
Type: filesandordirs; Name: "{app}\app"
Type: filesandordirs; Name: "{app}\Lib"
Type: dirifempty; Name: "{app}"

[Code]
var
  DesktopCheck: TNewCheckBox;
  NoteLabel: TNewStaticText;

{ Desktop shortcut checkbox and first-start note directly on the folder page:
  folder -> "Install" -> progress -> finish, without extra pages. }
procedure InitializeWizard();
begin
  DesktopCheck := TNewCheckBox.Create(WizardForm);
  DesktopCheck.Parent := WizardForm.SelectDirPage;
  DesktopCheck.Top := WizardForm.DirEdit.Top + WizardForm.DirEdit.Height + ScaleY(24);
  DesktopCheck.Left := WizardForm.DirEdit.Left;
  DesktopCheck.Width := WizardForm.SelectDirPage.Width - DesktopCheck.Left;
  DesktopCheck.Height := ScaleY(20);
  DesktopCheck.Caption := CustomMessage('DesktopIcon');
  { Keep the previous choice on updates, default: on for new installations }
  DesktopCheck.Checked := GetPreviousData('DesktopIcon', '1') = '1';

  NoteLabel := TNewStaticText.Create(WizardForm);
  NoteLabel.Parent := WizardForm.SelectDirPage;
  NoteLabel.Top := DesktopCheck.Top + DesktopCheck.Height + ScaleY(12);
  NoteLabel.Left := WizardForm.DirEdit.Left;
  NoteLabel.Width := WizardForm.SelectDirPage.Width - NoteLabel.Left;
  NoteLabel.AutoSize := False;
  NoteLabel.WordWrap := True;
  { never overlap the disk space line at the bottom of the page }
  NoteLabel.Height := WizardForm.DiskSpaceLabel.Top - NoteLabel.Top - ScaleY(4);
  if NoteLabel.Height > ScaleY(40) then NoteLabel.Height := ScaleY(40);
  if NoteLabel.Height < ScaleY(14) then NoteLabel.Visible := False;
  NoteLabel.Caption := CustomMessage('FirstStartNote');
end;

{ The ready page is skipped, so the folder page starts the installation:
  its button must say "Install", not "Next". }
procedure CurPageChanged(CurPageID: Integer);
begin
  if CurPageID = wpSelectDir then
    WizardForm.NextButton.Caption := SetupMessage(msgButtonInstall);
end;

procedure RegisterPreviousData(PreviousDataKey: Integer);
var
  V: String;
begin
  if DesktopCheck.Checked then V := '1' else V := '0';
  SetPreviousData(PreviousDataKey, 'DesktopIcon', V);
end;

function WantDesktopIcon(): Boolean;
begin
  if WizardSilent() then
    Result := GetPreviousData('DesktopIcon', '1') = '1'
  else
    Result := DesktopCheck.Checked;
end;

function StartsWithText(const S, Prefix: String): Boolean;
begin
  Result := (Prefix <> '') and (CompareText(Copy(S, 1, Length(Prefix)), Prefix) = 0);
end;

{ The setup runs without administrator rights: refuse folders that need them,
  instead of failing halfway through the installation. }
function DirHasForeignFiles(const Dir: String): Boolean;
var
  FindRec: TFindRec;
begin
  Result := False;
  if not DirExists(Dir) or FileExists(AddBackslash(Dir) + 'Murmel.exe') then Exit;
  if FindFirst(AddBackslash(Dir) + '*', FindRec) then
  try
    repeat
      if (FindRec.Name <> '.') and (FindRec.Name <> '..') then
      begin
        Result := True;
        Exit;
      end;
    until not FindNext(FindRec);
  finally
    FindClose(FindRec);
  end;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
var
  Dir: String;
begin
  Result := True;
  if CurPageID = wpSelectDir then
  begin
    { A folder that already holds other files (e.g. "Documents"): install into a
      subfolder "Murmel" instead, so updates and uninstall only ever touch Murmel's files. }
    if DirHasForeignFiles(WizardDirValue()) then
      WizardForm.DirEdit.Text := AddBackslash(WizardDirValue()) + 'Murmel';
    Dir := AddBackslash(WizardDirValue());
    if StartsWithText(Dir, AddBackslash(ExpandConstant('{commonpf64}'))) or
       StartsWithText(Dir, AddBackslash(ExpandConstant('{commonpf32}'))) or
       StartsWithText(Dir, AddBackslash(ExpandConstant('{win}'))) then
    begin
      MsgBox(CustomMessage('ProgramFilesNeedsAdmin'), mbError, MB_OK);
      Result := False;
    end;
  end;
end;

{ Stop a running Murmel (also its speech worker). Only processes started from the
  installation folder are ended. }
procedure StopMurmel(const AppDir: String);
var
  R: Integer;
  Cmd, D: String;
begin
  D := AddBackslash(AppDir);
  StringChangeEx(D, '''', '''''', True);
  Cmd := '-NoProfile -NonInteractive -Command "$d = ''' + D + '''; ' +
         'Get-Process -Name Murmel -ErrorAction SilentlyContinue | ' +
         'Where-Object { $_.Path -and $_.Path.StartsWith($d, [StringComparison]::OrdinalIgnoreCase) } | ' +
         'Stop-Process -Force -ErrorAction SilentlyContinue"';
  Exec(ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe'), Cmd, '', SW_HIDE,
       ewWaitUntilTerminated, R);
  Sleep(700);
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  { Silent updates have no Restart-Manager dialog; end Murmel there directly. }
  if WizardSilent() then
    StopMurmel(WizardDirValue());
  Result := '';
end;

procedure RemoveAutostart();
var
  V: String;
begin
  { Only remove the autostart entry if it points to this installation. }
  if RegQueryStringValue(HKCU, 'Software\Microsoft\Windows\CurrentVersion\Run', 'Murmel', V) then
    if Pos(Lowercase(AddBackslash(ExpandConstant('{app}'))), Lowercase(V)) > 0 then
      RegDeleteValue(HKCU, 'Software\Microsoft\Windows\CurrentVersion\Run', 'Murmel');
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  DataDir: String;
begin
  if CurUninstallStep = usUninstall then
  begin
    StopMurmel(ExpandConstant('{app}'));
    RemoveAutostart();
  end;
  if CurUninstallStep = usPostUninstall then
  begin
    DataDir := ExpandConstant('{userappdata}\Murmel');
    { Silent uninstall keeps the data (default answer: No). }
    if DirExists(DataDir) and not UninstallSilent() then
      if MsgBox(FmtMessage(CustomMessage('RemoveUserData'), [DataDir]), mbConfirmation,
                MB_YESNO or MB_DEFBUTTON2) = IDYES then
        DelTree(DataDir, True, True, True);
  end;
end;
