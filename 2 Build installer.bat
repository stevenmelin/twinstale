@echo off
cd /d "%~dp0"
set "ISCC=%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe"
if not exist "%ISCC%" set "ISCC=%ProgramFiles%\Inno Setup 6\ISCC.exe"
if not exist "%ISCC%" set "ISCC=%LocalAppData%\Programs\Inno Setup 6\ISCC.exe"
if not exist "%ISCC%" goto noinno
if not exist build\windows\TwinsTale.exe goto nogame
echo Building the installer...
"%ISCC%" installer\TwinsTale.iss
if errorlevel 1 goto failed
echo Done: build\installer\TwinsTale-Setup.exe
pause
exit /b 0
:noinno
echo Inno Setup 6 was not found. Get it free from jrsoftware.org, then run this again.
pause
exit /b 1
:nogame
echo Run "1 Build game.bat" first.
pause
exit /b 1
:failed
echo The installer failed. The real error is printed above.
pause
exit /b 1
