@echo off
rem  pico-os.bat: start PICO/OS. Double-click it.
rem  It starts Hercules, which starts PICO/OS, and then opens a terminal.
setlocal
cd /d "%~dp0"
if not exist system\hercules.cnf goto unpack
if not exist tools\find-hercules.bat goto unpack
title PICO/OS console
cd system
rem  Your own disk begins as a copy of the fresh one. A newer PICO/OS that
rem  you unpack over this one brings no system.disk, so your files stay.
if not exist system.disk copy fresh.disk system.disk >nul
if not exist system.disk goto nodisk
if not exist ..\printer md ..\printer
call ..\tools\find-hercules.bat
if not defined HERCEXE goto end
rem  A port inside this PC for the telephone line, another one for each
rem  start, so that two copies of PICO/OS do not get in each other's way
set /a PICOLINE=20000 + %RANDOM% %% 10000
set "HERCULES_RC="
if exist hercules.rc set "HERCULES_RC=hercules.rc"
if exist ..\wc3270\wc3270.exe start "PICO/OS terminal" /min cmd /c ..\terminal.bat wait
"%HERCEXE%" -f hercules.cnf
if not errorlevel 1 goto end
echo.
echo Hercules stopped with an error. Its messages may say why.
pause
:end
endlocal
goto :eof
:nodisk
echo The disk could not be made. Is this folder on a full or protected drive?
pause
goto end
:unpack
echo The other files of PICO/OS are not here. Please unpack the whole zip
echo into a folder first, and then run this file in that folder.
pause
