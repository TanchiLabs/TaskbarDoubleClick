#define Product "TaskbarDoubleClick"
#define Site "https://github.com/TanchiLabs/TaskbarDoubleClick"
[Setup]
AppId=TanchiLabs.TaskbarDoubleClick
AppName={#Product}
AppVersion=1.0.0
AppPublisher=TanchiLabs
AppPublisherURL=https://github.com/TanchiLabs
AppSupportURL={#Site}/issues
AppUpdatesURL={#Site}/releases
VersionInfoCompany=TanchiLabs
VersionInfoVersion=1.0.0.0
VersionInfoDescription=TaskbarDoubleClick Setup
DefaultDirName={localappdata}\TanchiLabs\TaskbarDoubleClick
DefaultGroupName=TaskbarDoubleClick
PrivilegesRequired=lowest
ArchitecturesAllowed=x64os and not arm64
ArchitecturesInstallIn64BitMode=x64os
MinVersion=10.0.19045
WizardStyle=modern dark includetitlebar
WizardBackColor=#14111F
WizardImageBackColor=#241B37
WizardImageFile=..\assets\wizard.png
WizardSmallImageFile=..\assets\mark.png
SetupIconFile=..\assets\app.ico
UninstallDisplayIcon={app}\TaskbarDoubleClick.exe
OutputDir=..\dist\v1.0.0
OutputBaseFilename=TaskbarDoubleClick-v1.0.0-x64-Setup
Compression=lzma2
SolidCompression=yes
DisableWelcomePage=no
DisableDirPage=no
DisableProgramGroupPage=yes
DisableReadyPage=yes
DisableFinishedPage=no
CloseApplications=no
LicenseFile=..\LICENSE
UninstallDisplayName=TaskbarDoubleClick
[Messages]
WelcomeLabel1=TaskbarDoubleClick
WelcomeLabel2=Every click, intentional.%n%nPrevent accidental taskbar application launches with a lightweight utility that requires a double-click to open closed pinned applications while preserving normal Windows taskbar behavior.%n%nNative C++  /  Offline  /  No telemetry%nAutomatic Windows startup with minimal background resource use.%n%nDeveloped by TanchiLabs  |  Version 1.0.0
FinishedHeadingLabel=Installation successful
FinishedLabel=Double-click a closed pinned app to open it. Manage automatic startup in Windows Settings > Apps > Startup, and remove TaskbarDoubleClick through Installed apps.%n%nDeveloped by TanchiLabs.
[Tasks]
Name: desktopicon; Description: "Create a desktop shortcut"; Flags: unchecked
Name: startup; Description: "Start automatically with Windows (manage afterward in Settings or Task Manager)"
[Files]
Source: "..\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\docs\Inno-Setup-License.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\build\TaskbarDoubleClick.exe"; DestDir: "{app}"; Flags: ignoreversion
[Icons]
Name: "{group}\TaskbarDoubleClick"; Filename: "{app}\TaskbarDoubleClick.exe"
Name: "{group}\Uninstall TaskbarDoubleClick"; Filename: "{uninstallexe}"
Name: "{autodesktop}\TaskbarDoubleClick"; Filename: "{app}\TaskbarDoubleClick.exe"; Tasks: desktopicon
[Registry]
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "TaskbarDoubleClick"; ValueData: """{app}\TaskbarDoubleClick.exe"""; Check: RegisterStartup
[Run]
Filename: "{app}\TaskbarDoubleClick.exe"; Description: "Start TaskbarDoubleClick now"; Flags: nowait postinstall skipifsilent
[Code]
const
  RunKey = 'Software\Microsoft\Windows\CurrentVersion\Run';
  Product = 'TaskbarDoubleClick';
var
  RestartPath: String;
  InstalledOK: Boolean;

function Legacy: String;
begin
  Result := ExpandConstant('{localappdata}\TaskbarDoubleClick\TaskbarDoubleClick.exe');
end;
function Previous: String;
begin
  Result := '';
  RegQueryStringValue(HKCU,'Software\Microsoft\Windows\CurrentVersion\Uninstall\TanchiLabs.TaskbarDoubleClick_is1','InstallLocation',Result);
  Result := RemoveBackslashUnlessRoot(Result);
end;
function RegisterStartup: Boolean;
begin
  Result := (Previous = '') or RegValueExists(HKCU, RunKey, Product) or (GetPreviousData('Managed', '') = '');
end;
function GetFileAttributes(Path: String): LongWord;
  external 'GetFileAttributesW@kernel32.dll stdcall';
function MakeTemp(dir,prefix: String; unique: LongWord; buffer: String): LongWord; external 'GetTempFileNameW@kernel32.dll stdcall';
function DriveType(root: String): LongWord; external 'GetDriveTypeW@kernel32.dll stdcall';
function DestinationError(dir: String): String;
var p: String; rec: TFindRec; temp: String;
begin
  Result := 'Choose a dedicated writable folder on a local drive. Existing folders must be empty.';
  if (Length(dir)>220) or (Copy(dir,2,2)<>':\') or (Length(dir)<4) then exit;
  if DriveType(Copy(dir,1,3))<>3 then exit;
  p := dir;
  while Length(p)>3 do begin
    if DirExists(p) and ((GetFileAttributes(p) and $400)<>0) then exit;
    p := ExtractFileDir(p);
  end;
  if (Previous<>'') and (CompareText(dir,Previous)<>0) then begin Result := 'Upgrade in the existing installation folder.'; exit; end;
  if DirExists(dir) and (CompareText(dir,Previous)<>0) and FindFirst(AddBackslash(dir)+'*',rec) then begin
    try repeat
      if (rec.Name<>'.') and (rec.Name<>'..') then exit;
    until not FindNext(rec); finally FindClose(rec); end;
  end;
  if DriveType(Copy(dir,1,3))<>3 then exit;
  p := dir;
  while not DirExists(p) do begin if Length(p)<=3 then exit; p := ExtractFileDir(p); end;
  SetLength(temp,260); if MakeTemp(p,'tdc',0,temp)=0 then exit; SetLength(temp,Pos(#0,temp)-1);
  if temp='' then exit;
  DeleteFile(temp);
  Result := '';
end;
function StopOwned(path: String): Boolean;
var locator, services, list, proc: Variant; i: Integer;
begin
  Result := False;
  locator := CreateOleObject('WbemScripting.SWbemLocator'); services := locator.ConnectServer('.', 'root\cimv2');
  list := services.ExecQuery('SELECT * FROM Win32_Process WHERE Name="TaskbarDoubleClick.exe"');
  for i := 0 to list.Count-1 do begin
    proc := list.ItemIndex(i);
    if not VarIsNull(proc.ExecutablePath) then
      if CompareText(proc.ExecutablePath,path)=0 then begin
        if proc.Terminate(0)<>0 then RaiseException('Close TaskbarDoubleClick and try again.');
        Result := True;
      end;
  end;
end;
function PrepareToInstall(var NeedsRestart: Boolean): String;
var v, path: String;
begin
  Result := DestinationError(ExpandConstant('{app}')); if Result<>'' then exit;
  path := ExpandConstant('{app}\TaskbarDoubleClick.exe');
  if RegQueryStringValue(HKCU,RunKey,Product,v) and (CompareText(v,'"'+Legacy+'"')<>0) and
    ((Previous='') or (CompareText(v,'"'+path+'"')<>0)) then begin
    Result := 'A different program owns the TaskbarDoubleClick startup command. Review it before continuing.'; exit;
  end;
  if FileExists(Legacy) then begin
    if Lowercase(GetSHA256OfFile(Legacy))<>'4eca1bd25aaa4f75232dd44b821a5a7f733372d10b4a85f62b607561b0e3c1cf' then begin
      Result := 'The existing legacy executable differs from the recognized build. Review it before migrating.'; exit;
    end;
    if StopOwned(Legacy) then RestartPath := Legacy;
  end;
  if Previous<>'' then if StopOwned(path) then RestartPath := path;
end;
procedure RegisterPreviousData(PreviousDataKey: Integer);
begin SetPreviousData(PreviousDataKey,'Managed','yes'); end;
procedure CurStepChanged(step: TSetupStep);
begin if step=ssDone then InstalledOK := True; end;
procedure DeinitializeSetup;
var code: Integer;
begin if (not InstalledOK) and (RestartPath<>'') then Exec(RestartPath,'','',SW_HIDE,ewNoWait,code); end;
procedure CurUninstallStepChanged(step: TUninstallStep);
var path,v: String;
begin
  if step=usUninstall then begin
    path := ExpandConstant('{app}\TaskbarDoubleClick.exe');
    StopOwned(path);
    if RegQueryStringValue(HKCU,RunKey,Product,v) and (CompareText(v,'"'+path+'"')=0) then RegDeleteValue(HKCU,RunKey,Product);
  end;
end;
procedure LinkClick(Sender: TObject);
var code: Integer;
begin ShellExec('open',TNewButton(Sender).Hint,'','',SW_SHOWNORMAL,ewNoWait,code); end;
procedure Link(parent: TWinControl; caption,url: String; y: Integer);
var b: TNewButton;
begin b:=TNewButton.Create(WizardForm); b.Parent:=parent; b.Caption:=caption; b.Hint:=url;
 b.SetBounds(WizardForm.WelcomeLabel2.Left,y,ScaleX(175),ScaleY(25)); b.OnClick:=@LinkClick; end;
procedure CurPageChanged(PageID: Integer);
begin if PageID=wpFinished then WizardForm.FinishedLabel.Caption := WizardForm.FinishedLabel.Caption + #13#10 + ExpandConstant('{app}'); if PageID=wpSelectTasks then if WizardForm.TasksList.Items.Count>=2 then WizardForm.TasksList.ItemEnabled[1] := False; end;
procedure BehaviorRow(Page: TWizardPage; Y, Symbol: Integer; Heading, Detail: String);
var image: TBitmapImage; labelText: TNewStaticText;
begin
  image := TBitmapImage.Create(Page);
  image.Parent := Page.Surface;
  image.SetBounds(0,ScaleY(Y),ScaleX(42),ScaleY(42));
  image.Bitmap.Width := 64; image.Bitmap.Height := 64;
  image.Stretch := True;
  with image.Bitmap.Canvas do begin
    Brush.Color := $371B24; Pen.Color := Brush.Color; Rectangle(0,0,64,64);
    Pen.Color := $FA8BA7; Pen.Width := 3;
    case Symbol of
      1: Ellipse(22,22,42,42);
      2: begin Ellipse(9,22,29,42); Ellipse(35,22,55,42); end;
      3: begin Rectangle(12,14,42,39); Rectangle(22,25,52,50); end;
      4: begin Ellipse(12,12,52,52); MoveTo(32,18); LineTo(32,32); LineTo(41,36); end;
    end;
  end;
  labelText := TNewStaticText.Create(Page);
  labelText.Parent := Page.Surface; labelText.Left := ScaleX(54); labelText.Top := ScaleY(Y);
  labelText.Caption := Heading; labelText.Font.Style := [fsBold];
  labelText := TNewStaticText.Create(Page); labelText.Parent := Page.Surface;
  labelText.AutoSize := False; labelText.WordWrap := True;
  labelText.SetBounds(ScaleX(54),ScaleY(Y+16),Page.SurfaceWidth-ScaleX(58),ScaleY(30));
  labelText.Caption := Detail;
end;
procedure InitializeWizard;
var page: TWizardPage; footer: TNewStaticText;
begin
  page := CreateCustomPage(wpWelcome,'How it works','Only supported pinned application buttons change.');
  BehaviorRow(page,0,1,'One click on a closed pin','The application stays closed.');
  BehaviorRow(page,50,2,'Double-click on a closed pin','The application opens.');
  BehaviorRow(page,100,3,'One click on a running application','Minimize, restore or switch windows as usual.');
  BehaviorRow(page,150,4,'One click on a system control','Start, Search, notifications, Wi-Fi, volume and the clock work as usual.');
  footer := TNewStaticText.Create(page); footer.Parent := page.Surface;
  footer.Top := ScaleY(204); footer.Caption := 'Mouse behavior outside the Windows taskbar stays native.';
  Link(WizardForm.WelcomePage,'TanchiLabs on GitHub','https://github.com/TanchiLabs',WizardForm.WelcomePage.ClientHeight-ScaleY(40));
  Link(WizardForm.FinishedPage,'Visit the project','{#Site}',WizardForm.FinishedPage.ClientHeight-ScaleY(90));
  Link(WizardForm.FinishedPage,'Report an issue','{#Site}/issues',WizardForm.FinishedPage.ClientHeight-ScaleY(62));
  Link(WizardForm.FinishedPage,'Explore TanchiLabs','https://github.com/TanchiLabs',WizardForm.FinishedPage.ClientHeight-ScaleY(34));
end;
