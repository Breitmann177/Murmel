@echo off
setlocal
cd /d "%~dp0"

rem --- Sprache der Meldungen = Windows-Anzeigesprache (Deutsch, sonst Englisch) ---------------
set "UILANG=en"
for /f "usebackq delims=" %%L in (`powershell -NoProfile -Command "(Get-UICulture).TwoLetterISOLanguageName" 2^>nul`) do set "UILANG=%%L"
if /i "%UILANG%"=="de" (
    set "T_TITLE=Murmel installieren"
    set "T_START=Murmel wird installiert ..."
    set "T_GPU=NVIDIA-Grafikkarte gefunden: GPU-Pakete werden mitinstalliert."
    set "T_DONE1=Fertig! Murmel steht jetzt im Startmenue und startet gleich."
    set "T_DONE2=Beim ersten Start wird das Sprachmodell geladen - einmalig, bis ~1,6 GB."
    set "T_NOPY1=Python 3.10 bis 3.13 - 64 Bit - fehlt."
    set "T_NOPY2=Bitte von https://www.python.org/downloads/ installieren"
    set "T_NOPY3=und dabei den Haken bei 'Add python.exe to PATH' setzen. Dann install.bat erneut starten."
    set "T_FAIL1=Installation fehlgeschlagen. Die Meldung oben zeigt, woran es lag."
) else (
    set "T_TITLE=Installing Murmel"
    set "T_START=Installing Murmel ..."
    set "T_GPU=NVIDIA GPU found: installing GPU packages."
    set "T_DONE1=Done! Murmel is now in the Start menu and starts in a moment."
    set "T_DONE2=The speech model is downloaded on the first start - once, up to ~1.6 GB."
    set "T_NOPY1=Python 3.10 to 3.13 - 64-bit - is missing."
    set "T_NOPY2=Please install it from https://www.python.org/downloads/"
    set "T_NOPY3=and tick 'Add python.exe to PATH'. Then run install.bat again."
    set "T_FAIL1=Installation failed. The message above shows why."
)
title %T_TITLE%
echo.
echo  %T_START%
echo.

rem --- Python 3.10 bis 3.13 finden -------------------------------------------
set "PY="
py -3.12 -c "" >nul 2>nul && set "PY=py -3.12"
if not defined PY py -3 -c "import sys; sys.exit(not (3,10) <= sys.version_info[:2] <= (3,13))" >nul 2>nul && set "PY=py -3"
if not defined PY python -c "import sys; sys.exit(not (3,10) <= sys.version_info[:2] <= (3,13))" >nul 2>nul && set "PY=python"
if not defined PY goto nopython

rem --- Virtuelle Umgebung und Pakete --------------------------------------------
if not exist ".venv\Scripts\python.exe" %PY% -m venv .venv
if errorlevel 1 goto fail
".venv\Scripts\python.exe" -m pip install --upgrade pip --quiet
set "REQ=requirements.txt"
where nvidia-smi >nul 2>nul && set "REQ=requirements-gpu.txt"
if "%REQ%"=="requirements-gpu.txt" echo  %T_GPU%
".venv\Scripts\python.exe" -m pip install -r "%REQ%"
if errorlevel 1 goto fail

rem --- Verknuepfung im Startmenue ----------------------------------------------
set "MURMEL_DIR=%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$d=$env:MURMEL_DIR; $s=(New-Object -ComObject WScript.Shell).CreateShortcut([Environment]::GetFolderPath('Programs')+'\Murmel.lnk'); $s.TargetPath=$d+'.venv\Scripts\pythonw.exe'; $s.Arguments='\"'+$d+'main.pyw\"'; $s.WorkingDirectory=$d; $s.IconLocation=$d+'assets\murmel.ico'; $s.Save()"

echo.
echo  %T_DONE1%
echo  %T_DONE2%
start "" ".venv\Scripts\pythonw.exe" "%~dp0main.pyw"
pause
exit /b 0

:nopython
echo  %T_NOPY1%
echo  %T_NOPY2%
echo  %T_NOPY3%
pause
exit /b 1

:fail
echo.
echo  %T_FAIL1%
pause
exit /b 1
