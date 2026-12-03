[Setup]
AppId=io.github.ejbur158x.audax
AppName=AUDAX
AppVersion={#AudaxVersion}
DefaultDirName={localappdata}\Programs\AUDAX
DefaultGroupName=AUDAX
UninstallDisplayIcon={app}\bin\AUDAX.exe
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=lowest
ChangesAssociations=yes
Compression=lzma2
SolidCompression=yes
OutputBaseFilename=AUDAX-windows-x64
SetupIconFile=..\..\..\share\icons\AppIcon\AU4_AppIcon.ico
LicenseFile=..\..\..\LICENSE.txt

[Files]
Source: "{#StageDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\AUDAX"; Filename: "{app}\bin\AUDAX.exe"

[Registry]
Root: HKCU; Subkey: "Software\Classes\.audax"; ValueType: string; ValueName: ""; ValueData: "AUDAX.Project"; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.audax\OpenWithProgids"; ValueType: string; ValueName: "AUDAX.Project"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.aup4\OpenWithProgids"; ValueType: string; ValueName: "AUDAX.Project"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.aup3\OpenWithProgids"; ValueType: string; ValueName: "AUDAX.Project"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\AUDAX.Project"; ValueType: string; ValueName: ""; ValueData: "AUDAX Project"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\AUDAX.Project\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: "{app}\bin\AUDAX.exe,0"
Root: HKCU; Subkey: "Software\Classes\AUDAX.Project\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\bin\AUDAX.exe"" ""%1"""
