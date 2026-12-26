@echo off
rem  pico-os.bat: start Hercules, which then starts PICO/OS.
rem  Double-click it, or type  pico-os  in a Command Prompt.
setlocal
cd /d "%~dp0"
if not exist hercules.cnf goto unpack
if not exist find-hercules.bat goto unpack
title PICO/OS console
call find-hercules.bat
if not defined HERCEXE goto end
set "HERCULES_RC="
if exist hercules.rc set "HERCULES_RC=hercules.rc"
"%HERCEXE%" -f hercules.cnf
if not errorlevel 1 goto end
echo.
echo Hercules stopped with an error. Its messages may say why.
pause
:end
endlocal
goto :eof
:unpack
echo The other files of PICO/OS are not here. Please unpack the whole zip
echo into a folder first, and then run this file in that folder.
pause
