@echo off
rem  find-hercules.bat: used by pico-os.bat and upgrade.bat.
rem  It sets HERCEXE, the place of hercules.exe, and PICOTZ, the hours
rem  between your clock and Greenwich. The current folder must be system.
set "HERCEXE="
set "TRY="
if not exist hercules-path.txt goto search
set /p TRY=<hercules-path.txt
call :try "%TRY%"
if defined HERCEXE goto zone

:search
rem  The one that came with PICO/OS
call :try "%CD%\..\hercules\hercules.exe"
if defined HERCEXE goto runtime
rem  Then this folder and the ones it is in, up to the drive
set "LOOK=:near"
call :climb "%CD%"
if defined HERCEXE goto zone
for /f "delims=" %%P in ('where hercules.exe 2^>nul') do call :try "%%P"
if defined HERCEXE goto zone
set "LOOK=:look"
call :climb "%CD%"
if defined HERCEXE goto zone
for %%F in ("%ProgramFiles%" "%ProgramFiles(x86)%" "%SystemDrive%" "%USERPROFILE%" "%USERPROFILE%\Downloads" "%USERPROFILE%\Documents" "%USERPROFILE%\Desktop") do call :look "%%~F"
if defined HERCEXE goto zone

echo Hercules was not found on this PC. It is the program that plays the
echo mainframe. README-1ST.txt says where to get it.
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

goto zone

:runtime
rem  This Hercules needs a package of Microsoft. Many PCs have it already.
set "VC90=%SystemRoot%\WinSxS\amd64_microsoft.vc90.crt_1fc8b3b9a1e18e3b_*"
dir /b /ad "%VC90%" >nul 2>nul
if not errorlevel 1 goto zone
echo Hercules, the program that plays the mainframe, needs a small free
echo package from Microsoft: the Visual C++ 2008 runtime. This PC does not
echo have it yet. You need to install it only once.
echo.
set "GO="
set /p GO=Shall Windows get it from Microsoft and install it now? (Y or N) 
if /i not "%GO%"=="Y" goto page
winget install --exact --id Microsoft.VCRedist.2008.x64 --source winget
dir /b /ad "%VC90%" >nul 2>nul
if not errorlevel 1 goto zone
:page
echo.
echo You can also get it yourself. Download and run vcredist_x64.exe from
echo   https://www.microsoft.com/download/details.aspx?id=26368
echo Then start this again.
echo.
pause
set "HERCEXE="
goto :eof

:zone
set "PICOTZ="
for /f %%Z in ('powershell -NoProfile -Command "(Get-Date).ToString('zzz').Replace(':','')" 2^>nul') do set "PICOTZ=%%Z"
goto :eof

:wrong
echo.
echo That is not hercules.exe. Please run this again.
pause
goto :eof

:climb
rem  Look in a folder, and then in the one it is in, up to the drive
set "UP=%~1"
if "%UP:~-1%"=="\" set "UP=%UP:~0,-1%"
call %LOOK% "%UP%"
if defined HERCEXE goto :eof
for %%F in ("%UP%\..") do set "NEXT=%%~fF"
if "%NEXT:~-1%"=="\" set "NEXT=%NEXT:~0,-1%"
if /i "%NEXT%"=="%UP%" goto :eof
call :climb "%NEXT%"
goto :eof

:near
call :try "%~1\hercules.exe"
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
