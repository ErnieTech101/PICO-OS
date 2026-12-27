@echo off
rem  find-hercules.bat: used by pico-os.bat and upgrade.bat.
rem  It sets HERCEXE, the place of hercules.exe, and PICOTZ, the hours
rem  between your clock and Greenwich.
set "HERCEXE="
set "TRY="
if not exist hercules-path.txt goto search
set /p TRY=<hercules-path.txt
call :try "%TRY%"
if defined HERCEXE goto zone

:search
for /f "delims=" %%P in ('where hercules.exe 2^>nul') do call :try "%%P"
if defined HERCEXE goto zone
for %%F in ("%ProgramFiles%" "%ProgramFiles(x86)%" "%SystemDrive%" "%USERPROFILE%" "%USERPROFILE%\Downloads" "%USERPROFILE%\Documents" "%USERPROFILE%\Desktop") do call :look "%%~F"
if defined HERCEXE goto zone

echo Hercules was not found on this PC. It is the program that plays the
echo mainframe. START-HERE.txt says where to get it.
echo.
echo If you have it, drag the file hercules.exe into this window and press
echo Enter. If not, just press Enter.
echo.
set "TRY="
set /p TRY=hercules.exe: 
if not defined TRY goto :eof
set "TRY=%TRY:"=%"
call :try "%TRY%"
if not defined HERCEXE goto wrong
>hercules-path.txt echo %HERCEXE%

:zone
set "PICOTZ="
for /f %%Z in ('powershell -NoProfile -Command "(Get-Date).ToString('zzz').Replace(':','')" 2^>nul') do set "PICOTZ=%%Z"
goto :eof

:wrong
echo.
echo That is not hercules.exe. Please run this again.
pause
goto :eof

:look
rem  Folders whose name has Hercules in it, and what is inside them
for /f "delims=" %%D in ('dir /b /ad "%~1\*Hercules*" 2^>nul') do call :dig "%~1\%%D"
goto :eof

:dig
for /f "delims=" %%P in ('dir /s /b "%~1\hercules.exe" 2^>nul') do call :try "%%P"
goto :eof

:try
if defined HERCEXE goto :eof
if /i not "%~nx1"=="hercules.exe" goto :eof
if exist "%~1" set "HERCEXE=%~f1"
goto :eof
