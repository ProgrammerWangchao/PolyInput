;=====================================================================
; PolyInput 安装包构建脚本（Inno Setup 7）
; 构建：& "C:\Program Files\Inno Setup 7\ISCC.exe" "PolyInput.iss"
; 说明：每用户安装（无需管理员），目录可选，安装后可选加入自启动
;=====================================================================
#define AppName "PolyInput"
#define AppVer "0.3.0"

[Setup]
AppId={{6C2F4B9A-3D1E-4A58-9B0C-D7E8F1A2B3C4}
AppName={#AppName} 多语言输入法
AppVersion={#AppVer}
AppPublisher=wangchao
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
PrivilegesRequired=lowest
OutputDir=.
OutputBaseFilename={#AppName}-Setup-{#AppVer}
SetupIconFile=PolyInput.ico
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
UninstallDisplayName={#AppName} 多语言输入法
UninstallDisplayIcon={app}\PolyInput.ico
; 保留用户运行时生成的配置文件（PolyInput.ini）不被卸载删除

[Languages]
Name: "chs"; MessagesFile: "compiler:Languages\ChineseSimplified.isl"

[Tasks]
Name: "startup"; Description: "开机自动启动 {#AppName}（推荐）"; GroupDescription: "附加选项："; Flags: checkedonce

[Files]
Source: "PolyInput.ahk"; DestDir: "{app}"; Flags: ignoreversion
Source: "PolyInput.ico"; DestDir: "{app}"; Flags: ignoreversion
Source: "README.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "AutoHotkey\AutoHotkey64.exe"; DestDir: "{app}\AutoHotkey"; Flags: ignoreversion
Source: "AutoHotkey\license.txt"; DestDir: "{app}\AutoHotkey"; Flags: ignoreversion

[Icons]
; 自启动项（shell:startup，当前用户）
Name: "{userstartup}\{#AppName}"; Filename: "{app}\AutoHotkey\AutoHotkey64.exe"; Parameters: """{app}\PolyInput.ahk"""; WorkingDir: "{app}"; IconFilename: "{app}\PolyInput.ico"; Comment: "{#AppName} 多语言输入法"; Tasks: startup
; 开始菜单：启动入口 + 卸载入口
Name: "{group}\{#AppName} 多语言输入法"; Filename: "{app}\AutoHotkey\AutoHotkey64.exe"; Parameters: """{app}\PolyInput.ahk"""; WorkingDir: "{app}"; IconFilename: "{app}\PolyInput.ico"
Name: "{group}\卸载 {#AppName}"; Filename: "{uninstallexe}"

[Run]
Filename: "{app}\AutoHotkey\AutoHotkey64.exe"; Parameters: """{app}\PolyInput.ahk"""; WorkingDir: "{app}"; Description: "立即运行 {#AppName}"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
; 清理运行日志；PolyInput.ini（用户配置）保留
Type: files; Name: "{app}\PolyInput-debug.log"

[Code]
// 仅结束"本应用实例"（命令行含 polyinput.ahk 的 AutoHotkey64.exe），不影响其他 AHK 脚本
procedure ClosePolyInput;
var
  PS: String;
  Shell: Variant;
begin
  PS := '-NoProfile -ExecutionPolicy Bypass -Command "Get-CimInstance Win32_Process -Filter ""Name=''AutoHotkey64.exe''"" | Where-Object { $PSItem.CommandLine -and $PSItem.CommandLine.ToLower().Contains(''polyinput.ahk'') } | ForEach-Object { Stop-Process -Id $PSItem.ProcessId -Force }"';
  try
    Shell := CreateOleObject('WScript.Shell');
    Shell.Run('powershell.exe ' + PS, 0, True);
    Sleep(500);
  except
    // 失败时静默跳过，不阻塞安装/卸载
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssInstall then
    ClosePolyInput;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usUninstall then
    ClosePolyInput;
end;
