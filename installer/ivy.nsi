; Ivy - the Windows installer (NSIS), built by the windows workflow. It installs for this Windows user only, into
; their own programs folder (no administrator prompt), so the game can replace its own files when it updates itself.
; Her save lives in %APPDATA%\ivy-haven and is only removed if the player says so when uninstalling.
;
;   makensis -DVERSION=0.2.12 -DSTAGE=<folder with Ivy.exe, Ivy.pck, ivy.ico> -DOUT=Ivy-Setup.exe ivy.nsi

Unicode true
Target amd64-unicode
!include "MUI2.nsh"

!ifndef VERSION
  !error "VERSION is required"
!endif
!ifndef STAGE
  !error "STAGE (the folder of game files) is required"
!endif
!ifndef OUT
  !define OUT "Ivy-Setup.exe"
!endif

!define NAME "Ivy"
!define UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Ivy"

Name "${NAME}"
OutFile "${OUT}"
InstallDir "$LOCALAPPDATA\Programs\Ivy"
InstallDirRegKey HKCU "${UNINST_KEY}" "InstallLocation"
RequestExecutionLevel user
SetCompressor /SOLID lzma
BrandingText "${NAME} ${VERSION}"
VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "${NAME}"
VIAddVersionKey "FileDescription" "${NAME} installer"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "ProductVersion" "${VERSION}"

!define MUI_ICON "${STAGE}\ivy.ico"
!define MUI_UNICON "${STAGE}\ivy.ico"
!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TITLE "Install ${NAME}"
!define MUI_WELCOMEPAGE_TEXT "This puts ${NAME} on your computer with a Start menu entry.$\r$\n$\r$\nNo administrator rights are needed. The game keeps itself up to date: each time it starts it looks for a newer version and installs it."
!define MUI_FINISHPAGE_RUN "$INSTDIR\Ivy.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Start ${NAME} now"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

Section "${NAME} (required)" SecGame
  SectionIn RO
  SetOutPath "$INSTDIR"
  SetOverwrite on
  Delete "$INSTDIR\Ivy.exe.new"
  Delete "$INSTDIR\Ivy.pck.new"
  File "${STAGE}\Ivy.exe"
  File "${STAGE}\Ivy.pck"
  File "${STAGE}\ivy.ico"

  CreateShortcut "$SMPROGRAMS\${NAME}.lnk" "$INSTDIR\Ivy.exe" "" "$INSTDIR\ivy.ico"

  WriteUninstaller "$INSTDIR\uninstall.exe"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayName" "${NAME}"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${UNINST_KEY}" "Publisher" "${NAME}"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayIcon" "$INSTDIR\ivy.ico"
  WriteRegStr HKCU "${UNINST_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNINST_KEY}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegStr HKCU "${UNINST_KEY}" "QuietUninstallString" '"$INSTDIR\uninstall.exe" /S'
  WriteRegDWORD HKCU "${UNINST_KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINST_KEY}" "NoRepair" 1
  WriteRegDWORD HKCU "${UNINST_KEY}" "EstimatedSize" 115000
SectionEnd

Section "Desktop shortcut" SecDesktop
  CreateShortcut "$DESKTOP\${NAME}.lnk" "$INSTDIR\Ivy.exe" "" "$INSTDIR\ivy.ico"
SectionEnd

!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
  !insertmacro MUI_DESCRIPTION_TEXT ${SecGame} "The game and a Start menu entry."
  !insertmacro MUI_DESCRIPTION_TEXT ${SecDesktop} "A shortcut on your desktop."
!insertmacro MUI_FUNCTION_DESCRIPTION_END

Section "Uninstall"
  Delete "$INSTDIR\Ivy.exe"
  Delete "$INSTDIR\Ivy.pck"
  Delete "$INSTDIR\Ivy.exe.new"
  Delete "$INSTDIR\Ivy.pck.new"
  Delete "$INSTDIR\ivy.ico"
  Delete "$INSTDIR\uninstall.exe"
  RMDir "$INSTDIR"
  Delete "$SMPROGRAMS\${NAME}.lnk"
  Delete "$DESKTOP\${NAME}.lnk"
  DeleteRegKey HKCU "${UNINST_KEY}"
  IfFileExists "$APPDATA\ivy-haven\*.*" 0 done
    IfSilent done
    MessageBox MB_YESNO|MB_ICONQUESTION|MB_DEFBUTTON2 "Erase her save too (her memory of you, everything)?$\r$\n$\r$\nChoose No to keep it: install her again and she'll remember." IDNO done
    RMDir /r "$APPDATA\ivy-haven"
  done:
SectionEnd
