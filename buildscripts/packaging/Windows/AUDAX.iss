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
Compression=lzma2
SolidCompression=yes
OutputBaseFilename=AUDAX-windows-x64
SetupIconFile=..\..\..\share\icons\AppIcon\AU4_AppIcon.ico
LicenseFile=..\..\..\LICENSE.txt

[Files]
Source: "{#StageDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\AUDAX"; Filename: "{app}\bin\AUDAX.exe"
