@echo off
title PROJECT: LEGENDS AWAKENED — Mobile Playtest Launcher
set "GODOT=C:\Users\omari\.gemini\antigravity\brain\c557562a-85b5-443b-bc36-fb256f4fae2f\scratch\godot_bin\Godot_v4.8-stable_win64.exe"
set "PROJ=%~dp0"
if "%PROJ:~-1%"=="\" set "PROJ=%PROJ:~0,-1%"
echo Launching PROJECT: LEGENDS AWAKENED in Portrait Mobile Preview (540x960)...
start "" "%GODOT%" --path "%PROJ%" --resolution 540x960
