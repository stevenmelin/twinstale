@echo off
cd /d "%~dp0"
echo [1/3] Checking for Godot...
if not exist godot.exe goto nogodot
if not exist build\windows mkdir build\windows
echo [2/3] Importing art and sound...
godot.exe --headless --import
if errorlevel 1 goto failed
echo [3/3] Building TwinsTale.exe...
godot.exe --headless --export-release Windows build/windows/TwinsTale.exe
if errorlevel 1 goto failed
if not exist build\windows\TwinsTale.exe goto failed
echo Done: build\windows\TwinsTale.exe
pause
exit /b 0
:nogodot
echo Put godot.exe (version 4.7.2) in this folder, then run this again.
pause
exit /b 1
:failed
echo The build failed. The real error is printed above.
pause
exit /b 1
