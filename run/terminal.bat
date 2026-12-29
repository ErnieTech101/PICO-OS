@echo off
rem  terminal.bat: open a 3270 terminal. PICO/OS must be running already.
rem  pico-os.bat opens the first one. Double-click this for another one.
setlocal
cd /d "%~dp0system"
if not exist ..\wc3270\wc3270.exe goto none
rem  Your own settings begin with large letters. An update leaves them alone.
if not exist terminal.wc3270 copy letters\large.wc3270 terminal.wc3270 >nul
if "%~1"=="wait" ping -n 7 127.0.0.1 >nul
rem  wc3270 opens a window with large letters from a small first one. That
rem  does not work if the name of the folder has a space in it.
set "HERE=%~dp0"
if not "%HERE: =%"=="%HERE%" goto plain
start "PICO/OS terminal" /min ..\wc3270\wc3270.exe terminal.wc3270
goto end
:plain
start "PICO/OS terminal" ..\wc3270\wc3270.exe +S terminal.wc3270
goto end
:none
echo The folder wc3270 is not here. Use your own 3270 terminal program, and
echo connect it to localhost, port 3270.
pause
:end
endlocal
