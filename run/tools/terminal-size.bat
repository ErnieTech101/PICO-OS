@echo off
rem  terminal-size.bat: choose the size of the letters in the terminal.
setlocal
cd /d "%~dp0..\system" 2>nul
if not exist letters\large.wc3270 goto unpack
title PICO/OS terminal size
echo How large shall the letters in the terminal be?
echo   1  small
echo   2  medium
echo   3  large
echo.
set "N="
set /p N=Type 1, 2 or 3: 
set "SIZE="
if "%N%"=="1" set "SIZE=small"
if "%N%"=="2" set "SIZE=medium"
if "%N%"=="3" set "SIZE=large"
echo.
if not defined SIZE goto none
copy /y letters\%SIZE%.wc3270 terminal.wc3270 >nul
if errorlevel 1 goto none
echo Done. The next terminal that you open has %SIZE% letters.
goto stop
:none
echo Nothing was changed.
goto stop
:unpack
echo The other files of PICO/OS are not here. Please unpack the whole zip.
:stop
echo.
pause
endlocal
