@echo off
rem  upgrade.bat: bring the files of an older PICO/OS into this one.
rem  Double-click it, or drag your old folder onto it.
setlocal
cd /d "%~dp0"
if not exist hercules.cnf goto unpack
if not exist find-hercules.bat goto unpack
title PICO/OS upgrade
set "OLD=%~1"
if defined OLD goto have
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
if exist "%OLD%\system.disk" set "OLD=%OLD%\system.disk"
for %%F in ("%OLD%") do set "OLD=%%~fF"
if /i "%OLD%"=="%CD%\system.disk" goto same
if not exist "%OLD%" goto nodisk
for %%F in ("%OLD%") do if not "%%~zF"=="2097152" goto nodisk
rem  Does the old folder already know where Hercules is?
for %%F in ("%OLD%") do set "WAS=%%~dpFhercules-path.txt"
if not exist hercules-path.txt if exist "%WAS%" copy /y "%WAS%" hercules-path.txt >nul
call find-hercules.bat
if not defined HERCEXE goto end

if not exist system.disk goto copy
if not exist fresh.disk copy /y system.disk fresh.disk >nul
:copy
copy /y "%OLD%" system.disk >nul
if errorlevel 1 goto nocopy
echo.
echo Hercules starts now, and does the rest by itself in about a minute.
echo Wait until you read:  THE UPGRADE IS DONE
echo.
ping -n 6 127.0.0.1 >nul
set "HERCULES_RC=upgrade.rc"
"%HERCEXE%" -f hercules.cnf
goto end

:same
echo.
echo That is this folder. Give the one that you used before.
goto stop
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
