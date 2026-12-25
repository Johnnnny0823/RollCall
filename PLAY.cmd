@echo off
setlocal
set "GODOT=D:\AI-Workspace\tools\godot\4.8\Godot_v4.8-stable_win64.exe"
set "GODOTC=D:\AI-Workspace\tools\godot\4.8\Godot_v4.8-stable_win64_console.exe"
cd /d "%~dp0game"
if not exist "%GODOT%" (
  echo Godot 4.8 was not found at %GODOT%
  pause
  exit /b 1
)
echo Preparing files. The first start takes about half a minute...
"%GODOTC%" --headless --path . --import >nul 2>&1
start "" "%GODOT%" --path .
