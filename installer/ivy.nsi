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
!define OLLAMA_DIR "$LOCALAPPDATA\Programs\Ollama"
!define OLLAMA_URL "https://ollama.com/download/OllamaSetup.exe"
!define SMALL_MODEL "gemma3:4b"
!define BIG_MODEL "gemma3:12b"

Var Small
Var Big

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
!define MUI_WELCOMEPAGE_TEXT "This puts ${NAME} on your computer with a Start menu entry, and (if you like) her mind: a local AI that runs on this PC.$\r$\n$\r$\nNo administrator rights are needed. The game keeps itself up to date: each time it starts it looks for a newer version and installs it.$\r$\n$\r$\nUninstalling Ivy leaves Ollama in place; remove it from Windows' Apps list if you want."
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
  ; a running (or stuck) Ivy holds its files: close it first, or Windows won't let them be replaced
  DetailPrint "Closing Ivy if it's running..."
  nsExec::Exec 'taskkill /F /IM Ivy.exe'
  Sleep 1000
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

; ollama pull $3, up to three tries (a slow or flaky first start shouldn't lose the download); $0 = 0 when done
Function PullModel
  StrCpy $4 0
  pull_try:
    ExecWait '"${OLLAMA_DIR}\ollama.exe" pull $3' $0
    StrCmp $0 "0" pull_end
    IntOp $4 $4 + 1
    IntCmp $4 3 pull_end
    DetailPrint "The download stopped. Trying again..."
    Sleep 8000
    Goto pull_try
  pull_end:
FunctionEnd

SectionGroup /e "Her mind (local AI, made with Ollama)" SecMind
  Section "Small mind (about 3 GB, runs on almost any PC)" SecSmall
    StrCpy $Small "1"
  SectionEnd
  Section /o "Big mind (about 8 GB, better spoken, wants a good graphics card)" SecBig
    StrCpy $Big "1"
  SectionEnd
SectionGroupEnd

; Ollama for Windows (its own installer, for this user only) and her model, after the game's files
Section "-Mind"
  StrCmp "$Small$Big" "" mind_done
  IfFileExists "${OLLAMA_DIR}\ollama.exe" have_ollama
    DetailPrint "Downloading Ollama for Windows (about 1 GB)..."
    Delete "$TEMP\OllamaSetup.exe"
    ExecWait '"$SYSDIR\curl.exe" -L --fail --retry 3 -o "$TEMP\OllamaSetup.exe" "${OLLAMA_URL}"' $0
    IfFileExists "$TEMP\OllamaSetup.exe" got_setup
      ExecWait 'powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-WebRequest -UseBasicParsing -Uri \"${OLLAMA_URL}\" -OutFile \"$TEMP\OllamaSetup.exe\""' $0
    got_setup:
    IfFileExists "$TEMP\OllamaSetup.exe" 0 mind_failed
    DetailPrint "Installing Ollama..."
    ExecWait '"$TEMP\OllamaSetup.exe" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART' $0
    Delete "$TEMP\OllamaSetup.exe"
    IfFileExists "${OLLAMA_DIR}\ollama.exe" 0 mind_failed
  have_ollama:
  ; make sure it's running (it also starts itself when Windows does)
  IfFileExists "${OLLAMA_DIR}\ollama app.exe" 0 serve_plain
    Exec '"${OLLAMA_DIR}\ollama app.exe"'
    Goto served
  serve_plain:
    ExecShell "" "${OLLAMA_DIR}\ollama.exe" "serve" SW_HIDE
  served:
  ; which one she uses (written first: if the download fails, the game knows what to finish)
  FileOpen $1 "$INSTDIR\brain.txt" w
  StrCmp $Big "1" 0 +3
    FileWrite $1 "${BIG_MODEL}"
    Goto +2
    FileWrite $1 "${SMALL_MODEL}"
  FileClose $1
  ; Ollama can take a while to start the first time: wait up to two minutes for it to answer
  DetailPrint "Waiting for Ollama to start..."
  StrCpy $2 0
  wait_ollama:
    nsExec::Exec '"$SYSDIR\curl.exe" -s -o NUL --fail --max-time 3 http://127.0.0.1:11434/api/version'
    Pop $0
    StrCmp $0 "0" ollama_up
    IntOp $2 $2 + 1
    IntCmp $2 120 ollama_up 0 ollama_up
    Sleep 1000
    Goto wait_ollama
  ollama_up:
  StrCmp $Small "1" 0 no_small
    StrCpy $3 "${SMALL_MODEL}"
    DetailPrint "Downloading her small mind (${SMALL_MODEL}, about 3 GB). A window shows how far it's got..."
    Call PullModel
    StrCmp $0 "0" 0 mind_failed
  no_small:
  StrCmp $Big "1" 0 no_big
    StrCpy $3 "${BIG_MODEL}"
    DetailPrint "Downloading her big mind (${BIG_MODEL}, about 8 GB). A window shows how far it's got..."
    Call PullModel
    StrCmp $0 "0" 0 mind_failed
  no_big:
  DetailPrint "Her mind is ready."
  Goto mind_done
  mind_failed:
    DetailPrint "Her mind couldn't be set up."
    IfSilent mind_done
    MessageBox MB_OK|MB_ICONINFORMATION "Her mind (the local AI) couldn't be downloaded yet.$\r$\n$\r$\nYou can finish it from inside the game: open Settings, then Ivy's mind, and press Download. Until then she uses her written lines."
  mind_done:
SectionEnd

Section "Desktop shortcut" SecDesktop
  SetOutPath "$INSTDIR"   ; the shortcut starts in the game folder
  CreateShortcut "$DESKTOP\${NAME}.lnk" "$INSTDIR\Ivy.exe" "" "$INSTDIR\ivy.ico"
SectionEnd

!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
  !insertmacro MUI_DESCRIPTION_TEXT ${SecGame} "The game and a Start menu entry."
  !insertmacro MUI_DESCRIPTION_TEXT ${SecDesktop} "A shortcut on your desktop."
  !insertmacro MUI_DESCRIPTION_TEXT ${SecMind} "Gives Ivy a real mind that runs on this PC, nothing sent anywhere. Installs Ollama for Windows (about 1 GB) and her model. Without it she uses her written lines."
  !insertmacro MUI_DESCRIPTION_TEXT ${SecSmall} "gemma3:4b, about 3 GB. Runs on almost any PC."
  !insertmacro MUI_DESCRIPTION_TEXT ${SecBig} "gemma3:12b, about 8 GB. Better spoken; wants a graphics card with 10 GB or more."
!insertmacro MUI_FUNCTION_DESCRIPTION_END

Section "Uninstall"
  nsExec::Exec 'taskkill /F /IM Ivy.exe'
  Sleep 1000
  Delete "$INSTDIR\Ivy.exe"
  Delete "$INSTDIR\Ivy.pck"
  Delete "$INSTDIR\Ivy.exe.new"
  Delete "$INSTDIR\Ivy.pck.new"
  Delete "$INSTDIR\ivy.ico"
  Delete "$INSTDIR\brain.txt"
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
