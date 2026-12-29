@echo off
rem  upgrade.bat: bring the files of an older PICO/OS into this one.
rem  Drag your old folder onto it. Or, if you unpacked a newer PICO/OS over
rem  this one, double-click it.
setlocal
cd /d "%~dp0system" 2>nul
if not exist hercules.cnf goto unpack
if not exist ..\tools\find-hercules.bat goto unpack
title PICO/OS upgrade
set "OLD=%~1"
if defined OLD goto have
if not exist system.disk goto ask
echo PICO/OS must not be running now. If it is, first type  /halt  and  quit
echo in its window.
echo.
echo Did you unpack a newer PICO/OS over this one? Then just press Enter.
echo.
echo Are your files in another PICO/OS folder? Then drag that folder into
echo this window, and press Enter. They take the place of the files here.
echo.
set /p OLD=Old folder, or just Enter: 
if defined OLD set "OLD=%OLD:"=%"
if not defined OLD set "OLD=%CD%"
goto have
:ask
echo This puts a copy of your own PICO/OS disk in this folder, and brings
echo that copy up to date. Your old folder does not change.
echo.
echo Is PICO/OS still running there? Then first type  /halt  and  quit
echo in its window.
echo.
echo Now drag your old PICO/OS folder into this window, and press Enter.
echo.
set /p OLD=Old folder: 
if not defined OLD goto end
set "OLD=%OLD:"=%"
:have
rem  Since version 1.0 the disk is in the folder system
if exist "%OLD%\system\system.disk" set "OLD=%OLD%\system"
if exist "%OLD%\system.disk" set "OLD=%OLD%\system.disk"
for %%F in ("%OLD%") do set "OLD=%%~fF"
if not exist "%OLD%" goto nodisk
for %%F in ("%OLD%") do if not "%%~zF"=="2097152" goto nodisk
rem  Does the old folder already know where Hercules is? (Used only if there
rem  is no Hercules in this one)
for %%F in ("%OLD%") do set "WAS=%%~dpFhercules-path.txt"
if not exist ..\hercules\hercules.exe if not exist hercules-path.txt if exist "%WAS%" copy /y "%WAS%" hercules-path.txt >nul
call ..\tools\find-hercules.bat
if not defined HERCEXE goto end

if /i "%OLD%"=="%CD%\system.disk" goto here
if exist system.disk copy /y system.disk before-upgrade.disk >nul
copy /y "%OLD%" system.disk >nul
if errorlevel 1 goto nocopy
goto go
:here
rem  A newer PICO/OS was unpacked over the old one: the disk is here already
copy /y system.disk before-upgrade.disk >nul
if errorlevel 1 goto nocopy
:go
if not exist ..\printer md ..\printer
echo.
echo Hercules starts now, and does the rest by itself in about a minute.
echo Wait until you read:  THE UPGRADE IS DONE
echo.
ping -n 6 127.0.0.1 >nul
set "HERCULES_RC=upgrade.rc"
"%HERCEXE%" -f hercules.cnf
goto end

:nodisk
echo.
echo There is no PICO/OS disk there. This file is missing:
echo   %OLD%
goto stop
:nocopy
echo.
echo The disk could not be copied. Is PICO/OS still running somewhere? Type
echo /halt  and  quit  in its window, and run this again.
:stop
echo.
pause
:end
endlocal
goto :eof
:unpack
echo The other files of PICO/OS are not here. Please unpack the whole zip
echo into a folder first, and then run this file in that folder.
pause
