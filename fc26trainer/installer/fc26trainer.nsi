; FC26 Trainer installer: installs for this Windows user only (no admin),
; adds a desktop shortcut and a Start menu entry, and an uninstaller in
; Settings, Apps, Installed apps.
Unicode true
!define APP "FC26 Trainer"
!define VER "1.0.0"
Name "${APP}"
OutFile "..\build\FC26TrainerSetup.exe"
InstallDir "$LOCALAPPDATA\Programs\FC26 Trainer"
RequestExecutionLevel user
SetCompressor /SOLID lzma
Icon "..\icon.ico"
UninstallIcon "..\icon.ico"
VIProductVersion "1.0.0.0"
VIAddVersionKey "ProductName" "${APP}"
VIAddVersionKey "FileDescription" "${APP} installer"
VIAddVersionKey "FileVersion" "${VER}"
VIAddVersionKey "LegalCopyright" "Pete Williams"

Page directory
Page instfiles
UninstPage uninstConfirm
UninstPage instfiles

Section "Install"
  SetOutPath "$INSTDIR"
  File "..\build\FC26 Trainer.exe"
  File "..\icon.ico"
  CreateShortcut "$DESKTOP\FC26 Trainer.lnk" "$INSTDIR\FC26 Trainer.exe" "" "$INSTDIR\icon.ico"
  CreateDirectory "$SMPROGRAMS\FC26 Trainer"
  CreateShortcut "$SMPROGRAMS\FC26 Trainer\FC26 Trainer.lnk" "$INSTDIR\FC26 Trainer.exe" "" "$INSTDIR\icon.ico"
  WriteUninstaller "$INSTDIR\Uninstall FC26 Trainer.exe"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\FC26Trainer" "DisplayName" "${APP}"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\FC26Trainer" "DisplayVersion" "${VER}"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\FC26Trainer" "Publisher" "Pete Williams"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\FC26Trainer" "DisplayIcon" "$INSTDIR\icon.ico"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\FC26Trainer" "UninstallString" '"$INSTDIR\Uninstall FC26 Trainer.exe"'
  WriteRegDWORD HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\FC26Trainer" "NoModify" 1
  WriteRegDWORD HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\FC26Trainer" "NoRepair" 1
SectionEnd

Section "Uninstall"
  Delete "$DESKTOP\FC26 Trainer.lnk"
  RMDir /r "$SMPROGRAMS\FC26 Trainer"
  Delete "$INSTDIR\FC26 Trainer.exe"
  Delete "$INSTDIR\icon.ico"
  Delete "$INSTDIR\Uninstall FC26 Trainer.exe"
  RMDir "$INSTDIR"
  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\FC26Trainer"
SectionEnd
