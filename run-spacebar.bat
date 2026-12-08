@echo off
setlocal
set "REQUIEM_DATA_DIR=%~dp0.requiem-data"
set "REQUIEM_LOG_FILE=%~dp0requiem.log"
if exist "%~dp0dist\" set "PATH=%~dp0dist;%PATH%"
if not "%~1"=="" set "REQUIEM_TOKEN=%~1"
start "Requiem" "%~dp0dist\requiem.exe"
endlocal